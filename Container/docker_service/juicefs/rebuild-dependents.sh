#!/bin/bash
# rebuild-dependents.sh — jfs-ol 挂载重建后，强制重建全部 bind 了 jfs-ol 的 swarm 服务
# 背景：FUSE 重挂（umount+remount）会作废该时刻之前创建的所有容器 bind（ENOTCONN，
# 宿主 ls 正常、容器内死）——2026-10-13 曾因此坏 19 个容器 18 小时。挂载每换一次
# （systemd→swarm 切换、任务重启、更新），依赖容器必须全部重建才恢复。
#
# 用法:
#   rebuild-dependents.sh check   看门狗用（Mac cron 每分钟）：检测宿主挂载 ID 变化，变了才重建
#   rebuild-dependents.sh run     立即重建（cutover / 手工恢复用）
#   rebuild-dependents.sh list    列出依赖服务（不动作）
#
# 检测原理：/proc/self/mountinfo 里 /docker-data/jfs-ol 的 mount ID 每次重挂都变；
# 挂载整个不在（任务重启中）时跳过，等新挂载出现再触发。
set -euo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UBU_HOST="zhangliu@100.82.246.114"
MGR_CTX="ubuntu-1"
MOUNT_POINT="/docker-data/jfs-ol"
STATE="$DIR/.mount-id"          # 上次见到的挂载 ID（gitignored 由 .gitignore 的 .last-sync 同级？否——见下）
LOCK="$DIR/.rebuild.lock"
MOUNT_SVC="juicefs_jfs-ol-mount"  # 挂载服务自身：spec 里也有 jfs-ol 路径，必须排除防自触发循环

# 注意：.mount-id/.rebuild.lock 需 gitignore；juicefs/.gitignore 已含 .last-sync，补两条
dependents() {
  docker --context "$MGR_CTX" service ls --format '{{.Name}}' 2>/dev/null | while read -r name; do
    [[ "$name" == "$MOUNT_SVC" ]] && continue
    if docker --context "$MGR_CTX" service inspect "$name" \
        --format '{{json .Spec.TaskTemplate.ContainerSpec.Mounts}}' 2>/dev/null | grep -q 'jfs-ol'; then
      echo "$name"
    fi
  done
}

current_mount_id() {
  ssh -o BatchMode=yes -o ConnectTimeout=10 "$UBU_HOST" \
    "awk '\$5==\"$MOUNT_POINT\"{print \$1}' /proc/self/mountinfo" 2>/dev/null || true
}

rebuild() {
  local svcs n
  svcs="$(dependents)"
  n="$(printf '%s' "$svcs" | grep -c . || true)"
  echo "== $(date '+%F %T') 重建 $n 个 jfs-ol 依赖服务（--no-resolve-image，不查 registry）"
  local s
  for s in $svcs; do
    echo "-- force update $s"
    docker --context "$MGR_CTX" service update --force --no-resolve-image "$s" >/dev/null 2>&1 \
      || echo "!! $s update 失败（下个 cron 周期或手工重试）"
  done
  echo "== 重建指令全部下发（滚动更新约 $((n * 15))s 内完成）；verify: docker service ls"
}

case "${1:-check}" in
  list)
    dependents ;;
  run)
    if ! mkdir "$LOCK" 2>/dev/null; then
      # 锁超龄 30 分钟视为上次残留，偷锁
      if [[ -n "$(find "$LOCK" -mmin +30 2>/dev/null)" ]]; then
        echo "残留锁超龄，清除后继续"; rmdir "$LOCK" 2>/dev/null || true; mkdir "$LOCK"
      else
        echo "另一个重建正在进行，退出"; exit 0
      fi
    fi
    trap 'rmdir "$LOCK" 2>/dev/null || true' EXIT
    rebuild ;;
  check)
    cur="$(current_mount_id)"
    if [[ -z "$cur" ]]; then
      echo "$(date '+%F %T') 挂载不存在（swarm 任务可能正在重启），跳过"
      exit 0
    fi
    old="$(cat "$STATE" 2>/dev/null || true)"
    if [[ "$cur" != "$old" ]]; then
      echo "挂载 ID 变化: ${old:-（无记录）} -> $cur"
      echo "$cur" > "$STATE"
      if [[ -n "$old" ]]; then
        "$0" run
      else
        echo "首次记录，仅建档不重建（cutover 后由手工 run 或下次变化触发）"
      fi
    fi ;;
  *) echo "用法: $0 check|run|list" >&2; exit 1 ;;
esac
