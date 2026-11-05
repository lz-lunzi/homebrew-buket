#!/bin/bash
# edge.sh — 远端节点公网入口生命周期工具（一个目录服务所有节点）
# 2026-10-13：随 cloudflared-edge/ 合入 cloudflared/ 单目录（节点路径 /docker-data/cloudflared/，edge 文件带 -edge 后缀）；
#             同日 edge 容器由 compose 迁入 swarm 栈（cloudflared/stack.yml 的 cloudflared-edge 服务），compose 文件已删除
# 新节点接入三步（不复制目录）：
#   1. nodes/nodes.sh 登记节点
#   2. edge.sh <node> init     # tunnel create + 凭证下发 + 部署 swarm 栈 + routing.yml 追加节点段
#   3. routing.yml 填 ingress → edge.sh <node> sync → edge.sh <node> route <域名>
# 用法:
#   edge.sh <node> init              新节点初始化
#   edge.sh <node> sync              渲染 routing.yml 该节点段 → 下发 config-edge.yml → 滚动重建 swarm 服务
#   edge.sh <node> route <hostname>  域名 CNAME 切到该节点 tunnel
#   edge.sh <node> info              查看该节点 tunnel 连接器状态
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
source "$ROOT/nodes/nodes.sh"

NODE="${1:?用法: $0 <node> init|sync|route <hostname>|info}"
ACTION="${2:?缺少操作: init|sync|route|info}"
TARGET_HOSTNAME="${3:-}"

ROUTING="$SCRIPT_DIR/routing.yml"
EDGE_DIR="/docker-data/cloudflared"           # 与 Mac tunnel 同目录，靠 -edge 后缀区分
EDGE_CONFIG="$EDGE_DIR/config-edge.yml"       # 渲染产物，勿手改
EDGE_CREDS="$EDGE_DIR/credentials-edge.json"  # 仅节点本地盘，不上 jfs-ol
CF_IMG="cloudflare/cloudflared:latest"
MGR_CTX="ubuntu-1"                            # swarm manager 的 docker context（与 nodes/nodes.sh 登记名一致）
EDGE_SVC="cloudflared_cloudflared-edge"       # swarm 栈 cloudflared 内的 edge 服务

HOST="$(ssh_host_for "$NODE")"
[[ -n "$HOST" ]] || { echo "错误: 节点 '$NODE' 未在 nodes/nodes.sh 登记" >&2; exit 1; }

# stack.sh 的节点参数用 hostname 口径（ubuntu/orbstack/ubuntu-home），nodes.sh 登记名是 ubuntu-1
stack_node() { case "$1" in ubuntu-1) echo ubuntu ;; *) echo "$1" ;; esac; }

# tunnel create 的凭证会写在 origincert 同目录，须用可写临时目录（cert.pem 只读挂载会失败）
cf_cert_dir() {
  [[ -f "$SCRIPT_DIR/cert.pem" ]] || {
    echo "错误: $SCRIPT_DIR/cert.pem 不存在（2026-10-10 凭证事故丢失，见 CERT-README.md）" >&2
    echo "  init/route/info 需要它，sync 不需要；恢复: cloudflared tunnel login 重新生成" >&2
    exit 1
  }
  local d
  d="$(mktemp -d)"
  cp "$SCRIPT_DIR/cert.pem" "$d/cert.pem"
  echo "$d"
}

tunnel_id_for() {
  sed -n "s/^# --- node: $1 tunnel: \(.*\) ---$/\1/p" "$ROUTING" | head -1
}

render_ingress() {
  awk -v n="$NODE" '
    /^# --- node:/ {
      m=$0; sub(/^# --- node: /, "", m); sub(/ ---$/, "", m)
      split(m, a, " "); cur=a[1]
      p=(cur==n); next
    }
    { if (p) print }
  ' "$ROUTING"
}

case "$ACTION" in
init)
  TID_EXISTING="$(tunnel_id_for "$NODE")"
  if [[ -n "$TID_EXISTING" ]]; then
    echo "节点 '$NODE' 已有 tunnel 段（$TID_EXISTING），无需 init"; exit 0
  fi
  CFDIR="$(cf_cert_dir)"
  trap 'rm -rf "$CFDIR"' EXIT
  echo "== 创建 tunnel ${NODE}-ingress ..."
  if ! docker run --rm -v "$CFDIR:/etc/cloudflared" "$CF_IMG" tunnel \
      --origincert /etc/cloudflared/cert.pem create "${NODE}-ingress"; then
    echo "错误: tunnel create 失败（重名时去 CF 后台删旧 tunnel 或换名）" >&2; exit 1
  fi
  TID="$(ls "$CFDIR" | grep -E '^[0-9a-f-]{36}\.json$' | sed 's/\.json$//')"
  [[ -n "$TID" ]] || { echo "错误: 未找到 tunnel 凭证文件" >&2; exit 1; }
  echo "== tunnel ID: $TID"
  printf '\n# --- node: %s tunnel: %s ---\n  # TODO: 在此添加该节点 ingress，例:\n  # - hostname: xxx.r9zbjcb.dpdns.org\n  #   service: http://host.docker.internal:<port>\n' \
    "$NODE" "$TID" >> "$ROUTING"
  echo "== routing.yml 已追加节点段"
  ssh "$HOST" "mkdir -p $EDGE_DIR"
  scp -q "$CFDIR/$TID.json" "$HOST:$EDGE_CREDS"
  ssh "$HOST" "chmod 644 $EDGE_CREDS"
  # edge 服务在 cloudflared swarm 栈内（2026-10-13 起），按目标节点约束部署整个栈
  "$ROOT/nodes/stack.sh" cloudflared deploy "$(stack_node "$NODE")"
  echo "== init 完成: 填 routing.yml ingress → edge.sh $NODE sync → edge.sh $NODE route <域名>"
  ;;

sync)
  TID="$(tunnel_id_for "$NODE")"
  [[ -n "$TID" ]] || { echo "错误: routing.yml 中没有 '$NODE' 的节点段" >&2; exit 1; }
  CFG="$(mktemp)"
  {
    echo "# 由 cloudflared/routing.yml 渲染（$(date '+%F %T')），勿手改——改 routing.yml 后重新 sync"
    echo "tunnel: $TID"
    echo "credentials-file: /etc/cloudflared/credentials.json"
    echo "protocol: http2"
    echo ""
    echo "ingress:"
    render_ingress
    echo "  - service: http_status:404"
  } > "$CFG"
  ssh "$HOST" "mkdir -p $EDGE_DIR"
  scp -q "$CFG" "$HOST:$EDGE_CONFIG"
  rm -f "$CFG"
  # config 是只读 bind，重启不重读——swarm 服务须滚动重建（force update 换 task）
  if docker --context "$MGR_CTX" service inspect "$EDGE_SVC" >/dev/null 2>&1; then
    docker --context "$MGR_CTX" service update --force "$EDGE_SVC" >/dev/null
    echo "== $NODE config 已下发并滚动重建 $EDGE_SVC"
  else
    echo "swarm 服务不存在，执行栈部署 ..."
    "$ROOT/nodes/stack.sh" cloudflared deploy "$(stack_node "$NODE")"
  fi
  ;;

route)
  [[ -n "$TARGET_HOSTNAME" ]] || { echo "用法: $0 <node> route <hostname>" >&2; exit 1; }
  TID="$(tunnel_id_for "$NODE")"
  [[ -n "$TID" ]] || { echo "错误: routing.yml 中没有 '$NODE' 的节点段" >&2; exit 1; }
  CFDIR="$(cf_cert_dir)"
  trap 'rm -rf "$CFDIR"' EXIT
  docker run --rm -v "$CFDIR:/etc/cloudflared" "$CF_IMG" tunnel \
    --origincert /etc/cloudflared/cert.pem route dns --overwrite-dns "$TID" "$TARGET_HOSTNAME" 2>&1 | grep -v " WRN "
  echo "== $TARGET_HOSTNAME 已指向 $NODE 的 tunnel $TID（curl 公网域名验证生效）"
  ;;

info)
  TID="$(tunnel_id_for "$NODE")"
  [[ -n "$TID" ]] || { echo "错误: routing.yml 中没有 '$NODE' 的节点段" >&2; exit 1; }
  CFDIR="$(cf_cert_dir)"
  trap 'rm -rf "$CFDIR"' EXIT
  docker run --rm -v "$CFDIR:/etc/cloudflared" "$CF_IMG" tunnel \
    --origincert /etc/cloudflared/cert.pem info "$TID" 2>&1 | grep -v " WRN "
  ;;

*) echo "未知操作: $ACTION（init|sync|route|info）" >&2; exit 1 ;;
esac
