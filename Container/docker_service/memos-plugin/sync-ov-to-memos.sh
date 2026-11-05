#!/usr/bin/env bash
# OpenViking → MemOS 记忆同步桥
# 轮询 openviking 会话，把新消息以 turn 形式沉淀进 memos-plugin。
# 状态存 /tmp/ov-memos-sync.state（最后处理的 mod_time）。
set -euo pipefail

OV="http://localhost:1933"
MEMOS="http://localhost:18799"
. "$(dirname "$0")/.secrets.env"   # 凭证外置（gitignored）
STATE_FILE="/tmp/ov-memos-sync.state"

# memos 登录拿 cookie
COOKIE=$(curl -sf -X POST "$MEMOS/api/v1/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"password\":\"$MEMOS_PASS\"}" -D - -o /dev/null | grep -i '^set-cookie' | cut -d' ' -f2 | cut -d';' -f1)
[ -n "${COOKIE:-}" ] || { echo "memos login failed"; exit 1; }

LAST="${1:-}"
if [ -z "$LAST" ] && [ -f "$STATE_FILE" ]; then LAST=$(cat "$STATE_FILE"); fi
NOW=$(date -u +%Y-%m-%dT%H:%M:%SZ)
echo "$NOW" > "$STATE_FILE"

SESSIONS=$(curl -sf "$OV/api/v1/sessions" -H "X-API-Key: $OVKEY" --max-time 20)

echo "$SESSIONS" | jq -c '.result[]' | while read -r sess; do
  MOD=$(echo "$sess" | jq -r '.mod_time')
  if [ -n "$LAST" ]; then
    [ "$MOD" \> "$LAST" ] || continue
  fi
  RAW_SID=$(echo "$sess" | jq -r '.session_id')
  ENC_SID=$(echo "$RAW_SID" | jq -rR @uri)
  CTX=$(curl -sf "$OV/api/v1/sessions/$ENC_SID/context" -H "X-API-Key: $OVKEY" --max-time 30) || continue
  echo "$CTX" | jq -c '
    .result.messages
    | reduce .[] as $m (
        {pairs: [], cur: null};
        if $m.role == "user" then
          {pairs: .pairs,
           cur: {user: ($m.parts | map(select(.type=="text") | .text) | join("\n")), assistant: ""}}
        elif $m.role == "assistant" and .cur != null then
          # tool-only 的 assistant 消息（无文本）不闭合 pair，等真正的文本回复
           (if (($m.parts | map(select(.type=="text") | .text) | join("\n")) == "") then .
        else {pairs: (.pairs + [.cur + {assistant: ($m.parts | map(select(.type=="text") | .text) | join("\n"))}]),
                     cur: null} end)
            else . end)
    | .pairs
    | map(select(.user != ""))' | jq -c '.[]' | while read -r turn; do
    USER_T=$(echo "$turn" | jq -r '.user' | head -c 4000)
    ASSIST_T=$(echo "$turn" | jq -r '.assistant' | head -c 4000)
    [ -n "$USER_T" ] || continue
    RESP=$(curl -sf -X POST "$MEMOS/api/v1/diag/simulate-turn?allow=1" \
      -H 'Content-Type: application/json' -H "Cookie: $COOKIE" \
      -d "$(jq -n --arg u "$USER_T" --arg a "$ASSIST_T" \
        '{agent:"openclaw", user:$u, assistant:$a}')" \
      --max-time 120) || { echo "turn sync failed: ${RAW_SID:0:30}"; continue; }
    # 关闭 episode 才触发 reward → L2 → L3 → 技能结晶链
    EP=$(echo "$RESP" | jq -r '.episodeId // empty')
    if [ -n "$EP" ]; then
      sleep 2
      curl -sf -X DELETE "$MEMOS/api/v1/episodes?episodeId=$EP" -H "Cookie: $COOKIE" --max-time 60 > /dev/null \
        || echo "episode close failed: $EP"
    fi
    echo "synced turn: user=${USER_T:0:40}"
  done
done
# ── 技能回流：memos 结晶技能 → openviking 技能库 ──
echo "$COOKIE" > /tmp/.ovm_cookie
SKILLS=$(curl -sf "$MEMOS/api/v1/skills" -H "Cookie: $COOKIE" --max-time 20)
echo "$SKILLS" | jq -c '.skills[]? | select(.status != "archived")' | while read -r sk; do
  SK_ID=$(echo "$sk" | jq -r '.id'); SK_NAME=$(echo "$sk" | jq -r '.name' | tr '_' '-')
  MARK="/tmp/.ovm_skill_$SK_ID"
  [ -f "$MARK" ] && continue
  GUIDE=$(curl -sf "$MEMOS/api/v1/skills/get?id=$SK_ID" -H "Cookie: $COOKIE" --max-time 20 | jq -r '.invocationGuide // .invocationguide // ""')
  [ -n "$GUIDE" ] || GUIDE=$(echo "$sk" | jq -r '.name')
  curl -sf -X POST "$OV/api/v1/skills" -H "X-API-Key: $OVKEY" -H 'Content-Type: application/json' \
    --max-time 60 -d "$(jq -n --arg n "$SK_NAME" --arg g "$GUIDE" \
      '{target_uri: ("viking://agent/skills/" + $n), wait: true,
        data: {name: $n, description: ($g | .[0:300]), content: $g, source: "memos-plugin"}}')" \
    > /dev/null && touch "$MARK" && echo "skill pushed: $SK_NAME"
done
echo "done. state=$NOW"
