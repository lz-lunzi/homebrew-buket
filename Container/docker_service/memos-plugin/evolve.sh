#!/usr/bin/env bash
# memos-plugin 进化驱动器
# 完整进化闭环：任务 turn → 用户正面反馈 → 关 episode → reward → trial pass → 晋升
set -euo pipefail

MEMOS="http://localhost:18799"
. "$(dirname "$0")/.secrets.env"   # 凭证外置（gitignored）：PASS

COOKIE=$(curl -sf -X POST "$MEMOS/api/v1/auth/login" \
  -H 'Content-Type: application/json' -d "{\"password\":\"$PASS\"}" \
  -D - -o /dev/null | grep -i '^set-cookie' | cut -d' ' -f2 | cut -d';' -f1)
[ -n "${COOKIE:-}" ] || { echo "login failed"; exit 1; }

# ── 一个完整任务：turn（含工具调用）→ 关 episode → 正面 feedback ──
run_task() {
  local USER_T="$1" ASSIST_T="$2" TOOL_JSON="$3"

  # 1) 任务 turn（simulate-turn 自动开 episode）
  TURN=$(curl -sf -X POST "$MEMOS/api/v1/diag/simulate-turn?allow=1" \
    -H 'Content-Type: application/json' -H "Cookie: $COOKIE" \
    -d "$(jq -n --arg u "$USER_T" --arg a "$ASSIST_T" --argjson t "$TOOL_JSON" \
      '{agent:"openclaw", user:$u, assistant:$a, toolCalls:$t}')" \
    --max-time 180)
  local EP=$(echo "$TURN" | jq -r '.episodeId')
  local TR=$(echo "$TURN" | jq -r '.traceId')
  echo "  turn: ep=$EP trace=$TR"

  # 2) 关 episode（后台触发 reward 链）
  curl -sf -X DELETE "$MEMOS/api/v1/episodes?episodeId=$EP" -H "Cookie: $COOKIE" --max-time 180 > /dev/null &
  CLOSE_PID=$!

  # 3) 关闭后提正面反馈（thumb_up → r_human 走 explicit 通道 → trial pass）
  sleep 5
  curl -sf -X POST "$MEMOS/api/v1/feedback" \
    -H 'Content-Type: application/json' -H "Cookie: $COOKIE" \
    -d "$(jq -n --arg ep "$EP" --arg tr "$TR" \
      '{channel:"explicit", polarity:"positive", magnitude:1.0,
        rationale:"任务成功完成，用户确认满意",
        episodeId:$ep, traceId:$tr}')" \
    --max-time 60 > /dev/null && echo "  feedback sent (explicit positive)"

  wait $CLOSE_PID 2>/dev/null || true
  echo "  evolution chain triggered for $EP"
}

case "${1:-}" in
  t1)  # 容器健康检查（强化 container-health 技能族）
    echo "== t1: container health check =="
    run_task "检查 nginx 容器健康状态，异常就重启" \
      "已检查：nginx healthy，跳过重启。" \
      '[{"name":"docker_inspect","input":{"container":"nginx"},"output":"{\"State\":{\"Health\":{\"Status\":\"healthy\"}}}"},{"name":"decision","input":{"action":"skip_restart"},"output":"healthy, skipped"}]'
    ;;
  t2)  # 偏好捕获（强化 prefs 技能族）
    echo "== t2: preference capture =="
    run_task "记一下：构建工具我偏好 pnpm" \
      "已记录：构建工具偏好 pnpm。" \
      '[{"name":"memory_store","input":{"key":"build_tool"},"output":"stored"}]'
    ;;
  t3)  # 测试设计（强化 testing 技能族）
    echo "== t3: api test design =="
    run_task "给搜索接口设计测试用例" \
      "等价类+边界值：关键词(空/1字/100字/特殊字符)、分页(0/1/最大值)、排序参数非法值。共 15 条。" \
      '[{"name":"test_case_gen","input":{"api":"/search"},"output":"15 cases"}]'
    ;;
  t4)  # 新任务类型：日志分析（诱导新技能）
    echo "== t4: log analysis (new skill) =="
    run_task "分析 nginx 日志找出 5xx 错误最多的接口" \
      "用 sort|uniq -c|sort -rn 聚合日志，top1 是 /api/v1/write（23 次 5xx）。建议检查该接口上游。" \
      '[{"name":"bash","input":{"cmd":"awk \"{print \\$7, \\$9}\" access.log | sort | uniq -c | sort -rn | head"},"output":"23 /api/v1/write 500\n11 /api/v1/search 502"}]'
    ;;
  t5)  # 新任务类型：配置审查（诱导新技能）
    echo "== t5: config review (new skill) =="
    run_task "审查一下这个 compose 有没有安全问题" \
      "发现 2 个问题：端口 0.0.0.0 暴露了管理界面；明文密码应改 secret。已给出修复建议。" \
      '[{"name":"file_read","input":{"path":"docker-compose.yml"},"output":"ports: 8080:8080\npassword: xxx"},{"name":"analysis","input":{},"output":"2 issues found"}]'
    ;;
  status)
    docker exec memos-plugin node -e "
const Database = require('better-sqlite3');
const db = new Database('/app/data/data/memos.db', {readonly: true});
console.log('=== skills ===');
db.prepare('SELECT name, status, eta, support, gain, trials_attempted ta, trials_passed tp FROM skills ORDER BY status, rowid').all().forEach(s=>console.log(\` \${s.name} [\${s.status}] eta=\${s.eta.toFixed(2)} support=\${s.support} trials=\${s.ta}/\${s.tp}\`));
db.prepare('SELECT status, COUNT(*) c FROM policies GROUP BY status').all().forEach(p=>console.log('policy:', p.status, p.c));
console.log('world models:', db.prepare('SELECT COUNT(*) c FROM world_model').get().c);
db.prepare('SELECT status, COUNT(*) c FROM skill_trials GROUP BY status').all().forEach(t=>console.log('trial:', t.status, t.c));
const t = db.prepare('SELECT COUNT(*) c, AVG(value) v FROM traces').get();
console.log(\`traces: \${t.c} avg_value=\${t.v.toFixed(3)}\`);
"
    ;;
  *) echo "usage: evolve.sh t1|t2|t3|t4|t5|status"; exit 1;;
esac
