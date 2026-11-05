#!/bin/bash
# stack.sh — Docker Swarm 栈部署器（2026-10-10）
# 拓扑: ubuntu(primary) + ubuntu-home(secondary) + orbstack(edge)；放置用 node.labels.tier，见 nodes/swarm.md
# 用法:
#   stack.sh <service> deploy [ubuntu|ubuntu-home|orbstack]   部署/更新栈（默认钉 ubuntu；P0 漂移/后备传 ubuntu-home 或 orbstack）
#   stack.sh <service> rm                         移除栈
#   stack.sh <service> ps                         栈任务状态
#   stack.sh <service> logs                       各服务日志（tail 80）
# 节点: ubuntu=主力(manager)  ubuntu-home=P0 后备(manager)  orbstack=Mac 兜底(manager)；quorum 3 manager 容忍 1 挂
# 设计:
#   - <service>/stack.yml: swarm 版编排（数据 bind /docker-data/jfs-ol/<service>，网络 external overlay svcnet）
#   - 渲染 = stack.yml + stack.override.yml（凭证，gitignored）+ 节点 label tier 约束片段
#     （docker compose config 本地合并），产物落 mktemp、部署后即删，永不入库
#   - 服务互访走 svcnet overlay DNS（服务名/别名），宿主端口仅 ingress 发布（两节点均可访问）
#   - 镜像: 公共镜像必须在「任务所在节点」自行 docker pull（禁止 Mac/OrbStack save|load 中转）；
#            本地镜像（*:local / 自建 tag）须在目标节点预构建。stack deploy 用 --resolve-image=never，
#            部署前目标节点本地必须已有镜像，否则任务会 Rejected No such image
set -euo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

SERVICE="${1:?用法: $0 <service> deploy|rm|ps|logs [node]}"
ACTION="${2:-ps}"
NODE="${3:-ubuntu}"
# 嵌套目录（如 shared/nginx）→ swarm 栈名用连字符（shared-nginx）
STACK_NAME="${SERVICE//\//-}"
MGR_CTX="orbstack"   # swarm manager 的 docker context（与 nodes/nodes.sh 登记名一致）

# 节点名 → label tier（与 docker node labels 对齐；deploy 注入 node.labels.tier）
node_tier() {
  case "$1" in
    ubuntu) echo primary ;;
    ubuntu-home) echo secondary ;;
    orbstack) echo edge ;;
    *) echo "错误: 未知节点 $1（无法映射 tier）" >&2; return 1 ;;
  esac
}

NET="svcnet"         # 全局共享 overlay 网络（stack 间互访）

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(dirname "$SCRIPT_DIR")"
STACK_FILE="$ROOT/$SERVICE/stack.yml"
OVERRIDE_FILE="$ROOT/$SERVICE/stack.override.yml"
source "$SCRIPT_DIR/nodes.sh"   # ssh_host_for：FUSE 守卫要用

[[ -f "$STACK_FILE" ]] || { echo "错误: 未找到 $STACK_FILE（swarm 版编排，区别于 compose 版 docker-compose.yml）" >&2; exit 1; }

render_stack() {  # $1=node  $2=输出文件
  local fargs=(-f "$STACK_FILE")
  if [[ -f "$OVERRIDE_FILE" ]]; then
    fargs+=(-f "$OVERRIDE_FILE")
    echo "包含 override: $OVERRIDE_FILE"
  fi
  # 自带 deploy.placement（constraints/preferences，如 cloudflared 主隧道）的服务跳过节点注入
  local json; json="$(mktemp)"
  docker compose "${fargs[@]}" config --format json > "$json"
  local frag; frag="$(mktemp)"
  local s n_inj=0
  { echo "services:"
    for s in $(docker compose "${fargs[@]}" config --services); do
      if [[ "$(jq -r --arg s "$s" '(.services[$s].deploy.placement.constraints // []) + (.services[$s].deploy.placement.preferences // []) | length' "$json")" -gt 0 ]]; then
        echo "  $s: 自带 placement，跳过约束注入" >&2
        continue
      fi
      local tier; tier="$(node_tier "$1")" || exit 1
      printf '  %s:\n    deploy:\n      placement:\n        constraints: [node.labels.tier == %s]\n' "$s" "$tier"
      n_inj=$((n_inj+1))
    done
  } > "$frag"
  [[ $n_inj -gt 0 ]] && fargs+=(-f "$frag")
  # compose config 与 stack deploy 的类型差异统一修：name: 删除；cpus 加引号（要 string）；
  # published 去引号（要 integer）；devices 长语法转短语法 string（compose config 归一化为
  # source/target/permissions 三行，stack deploy 只收 "- src:dst" 字符串，2026-10-13 juicefs 挂载栈实踩；
  # permissions 一律按默认 rwm 处理，需要非常规权限的栈不要用 devices）
  docker compose "${fargs[@]}" config \
    | sed -E '/^name:/d; s/(cpus:) *([0-9]+(\.[0-9]+)?) *$/\1 "\2"/; s/(published:) *"([0-9]+)"/\1 \2/' \
    | awk '
        /^    devices:$/ { print; in_dev=1; next }
        in_dev && /^ *- source: / { src=$0; sub(/^ *- source: */, "", src); next }
        in_dev && /^ *target: / { tgt=$0; sub(/^ *target: */, "", tgt); print "      - " src ":" tgt; next }
        in_dev && /^ *permissions: / { next }
        in_dev { in_dev=0 }
        { print }
      ' > "$2"
  rm -f "$frag" "$json"
}

ensure_net() {
  docker --context "$MGR_CTX" network inspect "$NET" >/dev/null 2>&1 || \
    docker --context "$MGR_CTX" network create -d overlay --attachable "$NET"
}

# jfs-ol FUSE 守卫（2026-10-11；2026-10-13 补 ubuntu-home）：rendered 栈 bind 了 /docker-data/jfs-ol 时，目标节点 FUSE 必须 active。
# FUSE 未挂时 bind 源是空本地目录 → 容器静默写本地盘、与网盘分叉，且无人察觉。
# 2026-10-13 juicefs 挂载体仍在 ubuntu-1 systemd（juicefs-ol-mount）——swarm 承载 FUSE 实测
# 不可行（stack deploy 忽略 privileged/devices/security_opt，apparmor 挡 mount，见 juicefs/README.md）；
# 同日变迁的只有元数据 redis：compose jfs-redis-ubuntu → swarm 栈 juicefs_jfs-redis（本地盘数据）。
#   - juicefs 栈自身是 redis 提供者，与挂载体无关，正常放行
#   - 其它栈：systemd active（常态）即放行
# ubuntu-home（2026-10-13）：挂载体仍是 systemd juicefs-ol-mount（本地.md 记录：无 writeback、无 cache-dir），
#   判 systemd active 即放行；ssh 不通时 fail-closed（节点不可达宁可不部署）

# 在目标节点直接拉取公共镜像（禁止 Mac→节点 save/load 中转）
pull_images_on_node() {  # $1=node  $2=rendered yml
  local node="$1" file="$2"
  local images
  images="$(awk '
    /^[[:space:]]*image:[[:space:]]*/ {
      img=$0
      sub(/^[[:space:]]*image:[[:space:]]*/, "", img)
      gsub(/["'"'"']/, "", img)
      if (img != "" && img !~ /:local$/ && img !~ /-local(:|$)/) print img
    }
  ' "$file" | sort -u)"
  [[ -n "$images" ]] || { echo "镜像拉取: 无可 pull 的公共镜像，跳过"; return 0; }

  local host="" ctx=""
  case "$node" in
    ubuntu)
      host="$(ssh_host_for ubuntu-1)"
      [[ -n "$host" ]] || { echo "错误: 节点 ubuntu-1 未登记，无法在目标机 pull" >&2; return 1; }
      ;;
    ubuntu-home)
      host="$(ssh_host_for ubuntu-home)"
      [[ -n "$host" ]] || { echo "错误: 节点 ubuntu-home 未登记，无法在目标机 pull" >&2; return 1; }
      ;;
    orbstack)
      ctx="orbstack"
      ;;
    *) echo "错误: 未知节点 $node" >&2; return 1 ;;
  esac

  local img fail=0
  while IFS= read -r img; do
    [[ -n "$img" ]] || continue
    if [[ -n "$host" ]]; then
      if ssh -o BatchMode=yes -o ConnectTimeout=15 "$host" "docker image inspect $(printf %q "$img") >/dev/null 2>&1"; then
        echo "镜像已存在@${node}: ${img} (skip pull)"
        continue
      fi
      echo "镜像拉取@${node}: ${img}"
      if ! ssh -o BatchMode=yes -o ConnectTimeout=15 "$host" "docker pull $(printf %q "$img")"; then
        echo "错误: ${node} 上 docker pull 失败: ${img}（勿改走 Mac 中转；检查该节点网络/镜像源）" >&2
        fail=1
      fi
    else
      if docker --context "$ctx" image inspect "$img" >/dev/null 2>&1; then
        echo "镜像已存在@${node}: ${img} (skip pull)"
        continue
      fi
      echo "镜像拉取@${node}: ${img}"
      if ! docker --context "$ctx" pull "$img"; then
        echo "错误: ${node} 上 docker pull 失败: ${img}" >&2
        fail=1
      fi
    fi
  done <<< "$images"
  [[ $fail -eq 0 ]] || return 1
  echo "镜像拉取@$node: 完成"
}

check_jfs_guard() {  # $1=node  $2=rendered 文件
  local node="$1" file="$2"
  grep -q "/docker-data/jfs-ol" "$file" || return 0
  local state="unknown"
  case "$node" in
    ubuntu)
      local host; host="$(ssh_host_for ubuntu-1)"
      [[ -n "$host" ]] || { echo "错误: 节点 ubuntu-1 未登记（nodes/nodes.sh），无法校验 FUSE" >&2; return 1; }
      local sysd; sysd="$(ssh -o BatchMode=yes -o ConnectTimeout=10 "$host" "systemctl is-active juicefs-ol-mount" 2>/dev/null || true)"
      if [[ "$SERVICE" == "juicefs" ]]; then
        if [[ "$sysd" == "active" ]]; then
          echo "错误: systemd juicefs-ol-mount 仍 active——先 ssh $host 'systemctl stop juicefs-ol-mount' 再部署 swarm 栈（防双挂载 stacked）" >&2
          return 1
        fi
        echo "jfs-ol 守卫: juicefs 是挂载提供栈且 systemd 已停，放行"
        return 0
      fi
      if [[ "$sysd" == "active" ]]; then
        state=active
      else
        local reps; reps="$(docker --context "$MGR_CTX" service ls --filter name=juicefs_jfs-ol-mount --format '{{.Replicas}}' 2>/dev/null | head -1)"
        [[ "$reps" == "1/1" ]] && state=active || state="inactive(systemd=$sysd, swarm=$reps)"
      fi
      ;;
    ubuntu-home)
      # 后备节点：挂载体是 systemd（本地.md 2026-10-12 接入记录；无 swarm 挂载栈）
      local host; host="$(ssh_host_for ubuntu-home)"
      [[ -n "$host" ]] || { echo "错误: 节点 ubuntu-home 未登记（nodes/nodes.sh），无法校验 FUSE" >&2; return 1; }
      local sysd; sysd="$(ssh -o BatchMode=yes -o ConnectTimeout=10 "$host" "mountpoint -q /docker-data/jfs-ol && systemctl is-active juicefs-ol-mount" 2>/dev/null || true)"
      if [[ "$sysd" == *"active"* ]]; then
        state=active
      else
        state="inactive(systemd=[$sysd])"
      fi
      ;;
    orbstack)
      state="$(docker --context orbstack ps --filter name=jfs-ol-mount-mac --filter status=running --format '{{.Names}}' 2>/dev/null | head -1)"
      [[ -n "$state" ]] && state=active || state=inactive
      ;;
  esac
  if [[ "$state" != "active" ]]; then
    echo "错误: $node 的 jfs-ol FUSE 未就绪（state='$state'），已中止部署。" >&2
    echo "      FUSE 未挂时 bind 源落到空本地目录，数据将与网盘分叉；先修挂载再部署。" >&2
    echo "      ubuntu: docker --context ubuntu-1 service ps juicefs_jfs-ol-mount | Mac: docker --context orbstack ps -f name=jfs-ol-mount-mac" >&2
    return 1
  fi
  echo "jfs-ol 守卫: $node FUSE active ✓"
}

case "$ACTION" in
  deploy)
    [[ "$NODE" == "ubuntu" || "$NODE" == "ubuntu-home" || "$NODE" == "orbstack" ]] || { echo "错误: 节点须为 ubuntu|ubuntu-home|orbstack" >&2; exit 1; }
    ensure_net
    local_dir="$(mktemp -d)"
    render_stack "$NODE" "$local_dir/stack.yml"
    check_jfs_guard "$NODE" "$local_dir/stack.yml" || { rm -rf "$local_dir"; exit 1; }
    # 公共镜像在目标节点自 pull；resolve-image=never 避免 manager 代拉，:local 用节点本地 tag
    pull_images_on_node "$NODE" "$local_dir/stack.yml" || { rm -rf "$local_dir"; exit 1; }
    docker --context "$MGR_CTX" stack deploy --resolve-image=never --with-registry-auth -c "$local_dir/stack.yml" "$STACK_NAME"
    rm -rf "$local_dir"
    sleep 3
    docker --context "$MGR_CTX" stack ps "$STACK_NAME"
    ;;
  rm)    docker --context "$MGR_CTX" stack rm "$STACK_NAME" ;;
  ps)    docker --context "$MGR_CTX" stack ps "$STACK_NAME" ;;
  logs)
    for s in $(docker --context "$MGR_CTX" stack services --format '{{.Name}}' "$STACK_NAME"); do
      docker --context "$MGR_CTX" service logs --tail 80 "$s"
    done ;;
  render)
    # 仅渲染最终 yml 到 stdout（含凭证，勿重定向到入库文件）：预演/排查用
    local_dir="$(mktemp -d)"
    render_stack "$NODE" "$local_dir/stack.yml"
    cat "$local_dir/stack.yml"
    rm -rf "$local_dir" ;;
  *) echo "未知操作: $ACTION（支持 deploy|rm|ps|logs|render）" >&2; exit 1 ;;
esac
