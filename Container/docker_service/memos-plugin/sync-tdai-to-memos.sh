#!/usr/bin/env bash
# TencentDB Agent Memory → MemOS 记忆同步桥
# 读 tdai L0 conversations（JSONL，docker exec），按 sessionKey 配对 user/assistant，
# 以 turn 沉淀进 memos-plugin 并关 episode（触发 L2/L3/技能链）。
# 状态：/tmp/tdai-memos-sync.state（已处理消息的最大 recordedAt）。
# 只同步 L0 原始对话；L1/L2/L3 是 tdai pipeline 派生物，不重复喂。
set -euo pipefail

MEMOS="http://localhost:18799"
. "$(dirname "$0")/.secrets.env"   # 凭证外置（gitignored）：MEMOS_PASS
TDAI_CONTAINER="${TDAI_CONTAINER:-tdai-memory-core}"
TDAI_DIR="/data/tdai-memory/conversations"
STATE_FILE="/tmp/tdai-memos-sync.state"

COOKIE=$(curl -sf -X POST "$MEMOS/api/v1/auth/login" \
  -H 'Content-Type: application/json' \
  -d "{\"password\":\"$MEMOS_PASS\"}" -D - -o /dev/null | grep -i '^set-cookie' | cut -d' ' -f2 | cut -d';' -f1)
[ -n "${COOKIE:-}" ] || { echo "memos login failed"; exit 1; }

LAST="${1:-}"
if [ -z "$LAST" ] && [ -f "$STATE_FILE" ]; then LAST=$(cat "$STATE_FILE"); fi
# 首跑只取近 24h，不回灌全量历史
[ -n "$LAST" ] || LAST=$(date -u -v-1d +%Y-%m-%dT%H:%M:%SZ)

MSGS=$(docker exec "$TDAI_CONTAINER" sh -c "ls '$TDAI_DIR' 2>/dev/null | sort | tail -2" \
  | while read -r f; do [ -n "$f" ] && docker exec "$TDAI_CONTAINER" cat "$TDAI_DIR/$f" 2>/dev/null; done \
  | jq -c --arg last "$LAST" '
      select((.role == "user" or .role == "assistant") and (.recordedAt > $last))')

[ -n "$MSGS" ] || { echo "no new tdai messages (last=$LAST)"; exit 0; }

MAX_TS=$(echo "$MSGS" | jq -s 'map(.recordedAt) | max')

echo "$MSGS" | jq -cs '
  sort_by(.recordedAt) | group_by(.sessionKey) | .[] |
  reduce .[] as $m (
      {pairs: [], cur: null};
      if $m.role == "user" then
        {pairs: .pairs, cur: {user: $m.content, assistant: ""}}
      elif $m.role == "assistant" and .cur != null then
        {pairs: (.pairs + [.cur + {assistant: $m.content}]), cur: null}
      else . end)
  | .pairs | .[] | select(.user != "")' | while read -r turn; do
  USER_T=$(echo "$turn" | jq -r '.user' | head -c 4000)
  ASSIST_T=$(echo "$turn" | jq -r '.assistant' | head -c 4000)
  [ -n "$USER_T" ] || continue
  RESP=$(curl -sf -X POST "$MEMOS/api/v1/diag/simulate-turn?allow=1" \
    -H 'Content-Type: application/json' -H "Cookie: $COOKIE" \
    -d "$(jq -n --arg u "$USER_T" --arg a "$ASSIST_T" \
      '{agent:"openclaw", user:$u, assistant:$a}')" \
    --max-time 120) || { echo "turn sync failed: user=${USER_T:0:30}"; continue; }
  EP=$(echo "$RESP" | jq -r '.episodeId // empty')
  if [ -n "$EP" ]; then
    sleep 2
    curl -sf -X DELETE "$MEMOS/api/v1/episodes?episodeId=$EP" -H "Cookie: $COOKIE" --max-time 60 > /dev/null \
      || echo "episode close failed: $EP"
  fi
  echo "synced turn: user=${USER_T:0:40}"
done

echo "$MAX_TS" > "$STATE_FILE"
echo "done. state=$MAX_TS"
