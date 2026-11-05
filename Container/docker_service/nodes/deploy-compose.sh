#!/bin/bash
# 算力节点部署器：一份 yml 部署到任意节点
# 约定：
#   - 服务 yml 只有一份：<service>/docker-compose.yml（仓库顶层，与本地服务同构）
#   - bind mount 统一写 /docker-data/<service>（各节点本机盘；根目录需一次性 sudo mkdir + chmod 1777）
#   - context 与节点同名，新节点在 ssh_host_for 登记
# 用法：deploy-compose.sh <node> <service> [up|down|ps|logs|pull|restart]
# 示例：deploy-compose.sh ubuntu-1 memos up

set -euo pipefail

NODE="${1:?用法: $0 <node> <service> [up|down|ps|logs|pull|restart]}"
SERVICE="${2:?缺少服务名}"
ACTION="${3:-up}"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
COMPOSE_FILE="$ROOT/$SERVICE/docker-compose.yml"
OVERRIDE_FILE="$ROOT/$SERVICE/stack.override.yml"
DATA_ROOT="/docker-data"

# 凭证 override（gitignored）存在时自动合并部署（compose 客户端本地合并后传远端）
COMPOSE_FARGS=(-f "$COMPOSE_FILE")
if [[ -f "$OVERRIDE_FILE" ]]; then
  COMPOSE_FARGS+=(-f "$OVERRIDE_FILE")
  echo "包含 override: $OVERRIDE_FILE"
fi

# 节点 → ssh 登录目标：统一登记在 nodes/nodes.sh（与 cloudflared/edge.sh 共用）
source "$SCRIPT_DIR/nodes.sh"

[[ -f "$COMPOSE_FILE" ]] || { echo "错误: 未找到 $COMPOSE_FILE" >&2; exit 1; }

# context 不存在则自动创建
if ! docker context inspect "$NODE" >/dev/null 2>&1; then
  SSH_HOST="$(ssh_host_for "$NODE")"
  [[ -n "$SSH_HOST" ]] || { echo "错误: 节点 '$NODE' 未登记（编辑 $0 的 ssh_host_for）" >&2; exit 1; }
  echo "创建 docker context '$NODE' -> ssh://$SSH_HOST"
  docker context create "$NODE" --docker "host=ssh://$SSH_HOST"
fi

case "$ACTION" in
  up)
  # 数据根约定：yml 统一挂 /docker-data/<service>，目标机不存在则自动建（根目录已 1777，普通权限可建）
  ssh -o BatchMode=yes "$(ssh_host_for "$NODE")" "mkdir -p $DATA_ROOT/$SERVICE"
  docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" up -d ;;
  down)    docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" down ;;
  ps)      docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" ps ;;
  logs)    docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" logs --tail 100 -f ;;
  pull)    docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" pull ;;
  restart) docker --context "$NODE" compose "${COMPOSE_FARGS[@]}" restart ;;
  *) echo "未知操作: $ACTION（支持 up|down|ps|logs|pull|restart）" >&2; exit 1 ;;
esac
