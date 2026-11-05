#!/usr/bin/env bash
# MemOS → TencentDB Agent Memory 反向同步桥
# 1) memos policies/world_model → tdai 场景块（直写 profiles scene_blocks 文件，API 可见）
# 2) memos active skills → tdai skill API（frontmatter markdown，需 team_id+agent_id）
# 3) memos 侧归档/删除 → tdai 侧同步删场景块/技能
# 状态：/tmp/memos-tdai-sync.state（JSON: "kind:id"→updated_at, "skill:id"→slug）
# ponytail: 技能只在首次推送（guide 后续演化不跟进 update）；要版本跟进时改走 skill/update（需 expected_version）。
set -euo pipefail

MEMOS_C="${MEMOS_C:-memos-plugin}"
TDAI_C="${TDAI_C:-tdai-memory-core}"
TDAI_PROFILE_DIR="/data/tdai-memory/profiles/team%3Adefault%7Cagent%3Adefault/scene_blocks"
TDAI_API="http://localhost:8420"
. "$(dirname "$0")/.secrets.env"   # 凭证外置（gitignored）：TDAI_KEY
TDAI_TEAM="team-default"
TDAI_AGENT="agt-ylqhp5j8m6"
STATE_FILE="/tmp/memos-tdai-sync.state"
[ -f "$STATE_FILE" ] || echo '{}' > "$STATE_FILE"

PAYLOAD=$(docker exec "$MEMOS_C" node -e '
const db = require("better-sqlite3")("/app/data/data/memos.db", {readonly:true});
const rows = [];
for (const p of db.prepare("SELECT id,updated_at,title,trigger,procedure,verification,boundary FROM policies WHERE status=?").all("active"))
  rows.push({kind:"policy", id:p.id, updated_at:p.updated_at, title:p.title,
    body:`# ${p.title}\n\n**Trigger**: ${p.trigger}\n\n**Procedure**: ${p.procedure}\n\n**Verification**: ${p.verification}\n\n**Boundary**: ${p.boundary}\n`});
for (const w of db.prepare("SELECT id,updated_at,title,body FROM world_model WHERE status=?").all("active"))
  rows.push({kind:"world", id:w.id, updated_at:w.updated_at, title:w.title, body:(w.body||w.title)+"\n"});
const skills = db.prepare("SELECT id,name,invocation_guide FROM skills WHERE status=?").all("active")
  .map(s => ({id:s.id, name:s.name, guide:s.invocation_guide||s.name}));
console.log(JSON.stringify({rows, skills}));
')

[ -n "$PAYLOAD" ] || { echo "memos dump failed"; exit 1; }

STATE=$(cat "$STATE_FILE")

# ── 1+3) 场景块：新增/变更写文件，消失的删文件 ──
CUR_KEYS=$(echo "$PAYLOAD" | jq -r '.rows[] | "\(.kind):\(.id)"')
while IFS= read -r kv; do
  ID="${kv#*:}"
  ROW=$(echo "$PAYLOAD" | jq -c --arg id "$ID" --arg k "${kv%%:*}" '.rows[] | select(.kind==$k and .id==$id)')
  [ -n "$ROW" ] || continue
  UA=$(echo "$ROW" | jq -r '.updated_at')
  [ "$(echo "$STATE" | jq -r --arg k "$kv" '.[$k] // empty')" = "$UA" ] && continue
  BODY=$(echo "$ROW" | jq -r '.body')
  docker exec -i "$TDAI_C" sh -c "cat > '$TDAI_PROFILE_DIR/memos-${ID}.md'" <<< "$BODY"
  STATE=$(echo "$STATE" | jq --arg k "$kv" --argjson v "$UA" '.[$k]=$v')
  echo "scenario upserted: $kv"
done <<< "$CUR_KEYS"

while read -r k; do
  case "$k" in policy:*|world:*) ;; *) continue ;; esac
  echo "$CUR_KEYS" | grep -qx "$k" && continue
  docker exec "$TDAI_C" rm -f "$TDAI_PROFILE_DIR/memos-${k#*:}.md"
  STATE=$(echo "$STATE" | jq --arg k "$k" 'del(.[$k])')
  echo "scenario removed: $k"
done < <(echo "$STATE" | jq -r 'keys[]')

# ── 2+3) 技能：active 未推 → create；已推但归档 → delete ──
SK_LIST=$(curl -sf -X POST "$TDAI_API/v3/skill/list" -H "Authorization: Bearer $TDAI_KEY" \
  -H "x-tdai-service-id: default" -H 'Content-Type: application/json' -d '{}' --max-time 15)

PAYLOAD_SKILLS=$(echo "$PAYLOAD" | jq -c '.skills[]')
while read -r sk; do
  [ -n "$sk" ] || continue   # 空列表时 printf 仍会吐一个空行，不能进循环体
      SK_ID=$(echo "$sk" | jq -r '.id')
  [ "$(echo "$STATE" | jq -r --arg k "skill:$SK_ID" '.[$k] // empty')" ] && continue
  NAME=$(echo "$sk" | jq -r '.name' | tr '_' '-')
  GUIDE=$(echo "$sk" | jq -r '.guide')
  DESC=$(echo "$GUIDE" | sed 's/^#* *//' | grep -m1 -v '^$' | head -c 200)
  CONTENT=$(jq -rn --arg n "$NAME" --arg d "$DESC" --arg g "$GUIDE" \
    '"---\nname: \($n)\ndescription: \($d)\nversion: 1\n---\n\n\($g)"')
  jq -n --arg n "$NAME" --arg c "$CONTENT" \
    '{name:$n, content:$c, team_id:"'"$TDAI_TEAM"'", agent_id:"'"$TDAI_AGENT"'"}' \
  | curl -sf -X POST "$TDAI_API/v3/skill/create" -H "Authorization: Bearer $TDAI_KEY" \
    -H "x-tdai-service-id: default" -H 'Content-Type: application/json' -d @- > /dev/null \
    && { STATE=$(echo "$STATE" | jq --arg k "skill:$SK_ID" --arg v "$NAME" '.[$k]=$v'); echo "skill pushed: $NAME"; } \
    || echo "skill push failed: $NAME"
done < <(printf '%s\n' "$PAYLOAD_SKILLS")

while read -r k; do
  SK_ID="${k#skill:}"
  echo "$PAYLOAD" | jq -e --arg id "$SK_ID" '.skills[] | select(.id==$id)' > /dev/null && continue
  SLUG=$(echo "$STATE" | jq -r --arg k "$k" '.[$k]')
  ENTRY=$(echo "$SK_LIST" | jq -c --arg n "$SLUG" '[.data.items[] | select(.name==$n)][0] // empty')
  [ -n "$ENTRY" ] && curl -sf -X POST "$TDAI_API/v3/skill/delete" -H "Authorization: Bearer $TDAI_KEY" \
    -H "x-tdai-service-id: default" -H 'Content-Type: application/json' \
    -d "$(echo "$ENTRY" | jq '{skill_id, expected_version:.version}')" > /dev/null \
    && { STATE=$(echo "$STATE" | jq --arg k "$k" 'del(.[$k])'); echo "skill removed: $SLUG"; }
done < <(echo "$STATE" | jq -r 'to_entries[] | select(.key | startswith("skill:")) | .key')

echo "$STATE" > "$STATE_FILE"
echo "done. $(echo "$STATE" | jq 'keys | length') tracked"
