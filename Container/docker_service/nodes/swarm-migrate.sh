#!/bin/bash
# swarm-migrate.sh — Phase 2 维护窗口数据迁移执行器（Mac → ubuntu /docker-data）
# 用法：bash nodes/swarm-migrate.sh [--dry-run] [--jfs] [--local]  （默认全跑）
# 前提：Mac 业务容器已停（§1），juicefs-ol-mount ubuntu 侧 active
set -euo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
cd "$(dirname "$0")/.."
REPO="$(pwd)"
RUSER=zhangliu@100.113.73.61
# SSH 密码由环境变量 SSHPASS 提供（sshpass -e），真实值不入库；运行前 export SSHPASS=...
RS="sshpass -e rsync -a --exclude log/"
DRY=""; [[ "${1:-}" == "--dry-run" ]] && DRY="--dry-run"
JFS=1; LOC=1
for a in "$@"; do
  [[ "$a" == "--jfs" ]] && LOC=""
  [[ "$a" == "--local" ]] && JFS=""
done
FAILS=0


# ---- jfs-ol 组（文件/数据库卷 → /docker-data/jfs-ol/<service>/）----
JFS_PAIRS=(
  "omniroute/data/redis|omniroute/redis"
  "ai-gateway/data|ai-gateway/data"
  "openviking/data|openviking/data"
  "tencentdb-agent-memory/data/memory-core|tencentdb-agent-memory/memory-core"
  "tencentdb-agent-memory/data/memory-hub|tencentdb-agent-memory/memory-hub"
  "tencentdb-agent-memory/data/memory-proxy|tencentdb-agent-memory/memory-proxy"
  "memos-plugin/data|memos-plugin/data"
  "deepseek-harness/data|deepseek-harness/data"
  "multica/data/postgres|multica/postgres"
  "multica/data/uploads|multica/uploads"
  "nanomuse/data/cloud|nanomuse/cloud"
  "nanomuse/data/app|nanomuse/app"
  "nanomuse/workspace|nanomuse/workspace"
  "openmuse/data/api|openmuse/api"
  "openmuse/data/browser-profiles|openmuse/browser-profiles"
  "opendots/data/app|opendots/app"
  "omnigent/data/postgres|omnigent/postgres"
  "omnigent/data/artifacts|omnigent/artifacts"
  "cumora/postgres-data|cumora/postgres"
  "cumora/data/redis|cumora/redis"
  "litellm/postgres-data|litellm/postgres"
  "gotify/data|gotify/data"
  "penguin-harness/data|penguin-harness/data"
  "9router/data|9router-home/data"
  "9router/data/codem-home|9router-home/codem-home"
  "open-connector/data|open-connector/data"
  "dpanel/data|dpanel/data"
  "dockge/data|dockge/data"
  "data-tmp/omniroute|omniroute/data"
)
# ---- 节点本地盘组（凭证/配置 → /docker-data/<service>/）----
LOC_PAIRS=(
  "ai-gateway/config.yml|ai-gateway/"
  "tencentdb-agent-memory/config/|tencentdb-agent-memory/"
  "nanomuse/config/config.toml|nanomuse/"
  "litellm/config.yaml|litellm/"
  "cliproxyapi/config.yaml|cliproxyapi/"
  "cliproxyapi/auths/|cliproxyapi/auths/"
  "proxy/config.json|proxy/"
  "proxy/data/mihomo/|proxy/mihomo/"
  "proxy/clash.yaml|proxy/"
  "proxy/nginx.conf|proxy/"
  "shared/nginx/nginx.conf|shared/"
  "shared/nginx/htpasswd-paseo|shared/"
  "shared/nginx/htpasswd-youtu|shared/"
  "cloudflared/config.yml|cloudflared/"
  "cloudflared/credentials.json|cloudflared/"
"tailcat/data/|tailcat/"
)

# 目标目录预建（rsync 远端只建末级目录，父级缺失会 mkdir 失败断流）
PRE=""
for pair in "${JFS_PAIRS[@]}"; do PRE="$PRE /docker-data/jfs-ol/${pair#*|}"; done
sshpass -e ssh -o ConnectTimeout=8 $RUSER "mkdir -p$PRE /docker-data/{ai-gateway,tencentdb-agent-memory,nanomuse,litellm,cliproxyapi,proxy,shared,cloudflared}" || echo '预建目录失败（可能 ssh 断，继续尝试）'

[[ -n "$JFS" ]] && {
  echo '=== [0] omniroute named volume 拷出（OrbStack VM 内路径不可直接 rsync）==='
  [[ -n "$DRY" ]] || {
    mkdir -p "$REPO/data-tmp/omniroute"
    docker run --rm -v omniroute-data:/src -v "$REPO/data-tmp/omniroute:/dst" alpine cp -a /src/. /dst/
  }
  for pair in "${JFS_PAIRS[@]}"; do
    src="${REPO}/${pair%%|*}"; dst="/docker-data/jfs-ol/${pair#*|}/"
    [[ -e "$src" ]] || { echo "SKIP（源不存在）$src"; continue; }
    echo ">> ${pair%%|*}  →  $dst"
    $RS $DRY "$src/" "$RUSER:$dst" || { echo "FAIL: ${pair%%|*}"; FAILS=$((FAILS+1)); }
  done
}
[[ -n "$LOC" ]] && {
  echo '=== 本地盘组（凭证/配置）==='
  for pair in "${LOC_PAIRS[@]}"; do
    src="${REPO}/${pair%%|*}"; dst="/docker-data/${pair#*|}"
    [[ -e "$src" ]] || { echo "SKIP（源不存在）$src"; continue; }
    echo ">> ${pair%%|*}  →  $dst"
    $RS $DRY "$src" "$RUSER:$dst" || { echo "FAIL: ${pair%%|*}"; FAILS=$((FAILS+1)); }
  done
}
echo "=== 失败条数：${FAILS}（0=全部成功）==="
exit $FAILS
echo '=== 完成（hermes zfs→jfs-ol 与 archive/bitwarden 预迁移另见 cutover 剧本）==='
