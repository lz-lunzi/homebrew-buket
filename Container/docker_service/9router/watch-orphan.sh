#!/bin/bash
# watch-orphan.sh — 检测 9router Swarm task↔container 失同步并自动恢复
# 背景：task Complete / Running=0，但孤儿容器仍 Up 且 ingress 无 :20131 →
# cloudflared connection refused → CF 502（2026-10-20 13:06–13:12）。
# 勿只 scale；勿同时滚 cloudflared。
#
# 判定：Swarm ingress 下容器 Ports 常只有 20128/tcp（宿主 :20131 由 mesh 发布），
# 不能靠 Ports 缺 20131 判孤儿。孤儿 = Up 容器的 task id 不在 desired-running 集合。
#
# 用法:
#   watch-orphan.sh check   看门狗（Mac cron 每分钟）
#   watch-orphan.sh repair  立即清孤儿 + force start-first
#   watch-orphan.sh status  只打印检测结果
#
set -euo pipefail
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MGR_CTX="orbstack"
SVC="9router_9router"
UBU_HOST="zhangliu@ubuntu"
PORT=20131
LOCK="$DIR/.watch-orphan.lock"
LOG="$DIR/watch-orphan.log"

log() { echo "$(date "+%F %T") $*" | tee -a "$LOG"; }

running_task_ids() {
  docker --context "$MGR_CTX" service ps "$SVC" --filter desired-state=running \
    --format "{{.ID}}" 2>/dev/null || true
}

running_tasks_human() {
  docker --context "$MGR_CTX" service ps "$SVC" --filter desired-state=running \
    --format "{{.ID}} {{.CurrentState}}" 2>/dev/null || true
}

host_port_ok() {
  ssh -o BatchMode=yes -o ConnectTimeout=8 "$UBU_HOST" \
    "ss -ltn | grep -q \":${PORT} \"" 2>/dev/null
}

health_ok() {
  local code
  code="$(ssh -o BatchMode=yes -o ConnectTimeout=8 "$UBU_HOST" \
    "curl -sS -m 4 -o /dev/null -w \"%{http_code}\" http://127.0.0.1:${PORT}/api/health" 2>/dev/null || echo 000)"
  [[ "$code" == "200" ]]
}

# 打印: container_id task_id（仅 Up）
list_up_containers() {
  ssh -o BatchMode=yes -o ConnectTimeout=8 "$UBU_HOST" bash -s <<'REMOTE'
# Skip emergency / coco.keep containers (not Swarm tasks)
for c in $(docker ps -q --filter name=9router); do
  name=$(docker inspect -f "{{.Name}}" "$c" 2>/dev/null | sed "s#^/##")
  keep=$(docker inspect -f "{{index .Config.Labels \"coco.keep\"}}" "$c" 2>/dev/null || true)
  case "$name" in *emergency*) continue ;; esac
  [ "$keep" = "1" ] && continue
  tid=$(docker inspect -f "{{index .Config.Labels \"com.docker.swarm.task.id\"}}" "$c" 2>/dev/null || true)
  echo "$c ${tid:-none}"
done
REMOTE
}

# 孤儿: Up 且 task id 不在 running 集合（含无 label）
list_orphan_ids() {
  local running ids line cid tid
  running="$(running_task_ids | tr "\n" " ")"
  while read -r cid tid; do
    [[ -z "${cid:-}" ]] && continue
    if [[ -z "$tid" || "$tid" == "none" ]]; then
      echo "$cid"
      continue
    fi
    # task id 前缀匹配（service ps 短 ID vs inspect 全 ID）
    if ! echo " $running " | grep -q " ${tid:0:12}"; then
      # 也试全量包含
      if ! echo " $running " | grep -q "$tid"; then
        echo "$cid"
      fi
    fi
  done < <(list_up_containers)
}


# Swarm rebuilt: service may be gone — do not loop force-update / kill emergency
service_exists() {
  docker --context "$MGR_CTX" service inspect "$SVC" >/dev/null 2>&1
}

needs_repair() {
  local rt orphans
  rt="$(running_tasks_human)"
  orphans="$(list_orphan_ids | tr "\n" " ")"
  if [[ -z "$(echo "$rt" | grep -E "Running|Starting" || true)" ]]; then
    log "DETECT: no running task; orphans=${orphans:-none}"
    return 0
  fi
  if ! host_port_ok; then
    log "DETECT: :${PORT} not listening; orphans=${orphans:-none}"
    return 0
  fi
  if ! health_ok; then
    log "DETECT: local /api/health not 200; orphans=${orphans:-none}"
    return 0
  fi
  if [[ -n "${orphans// /}" ]]; then
    log "DETECT: leftover orphans (task desync)=${orphans}"
    return 0
  fi
  return 1
}

acquire_lock() {
  if ! mkdir "$LOCK" 2>/dev/null; then
    if [[ -n "$(find "$LOCK" -mmin +15 2>/dev/null)" ]]; then
      log "stale lock, clearing"; rmdir "$LOCK" 2>/dev/null || true; mkdir "$LOCK"
    else
      log "another repair in progress, exit"; return 1
    fi
  fi
  trap "rmdir \"$LOCK\" 2>/dev/null || true" EXIT
  return 0
}

repair() {
  acquire_lock || return 0
  if ! service_exists; then
    log "REPAIR skip: service $SVC missing (swarm rebuilt? keep emergency)"
    return 0
  fi
  log "REPAIR begin"
  local ids id
  ids="$(list_orphan_ids || true)"
  for id in $ids; do
    log "rm -f orphan $id"
    ssh -o BatchMode=yes -o ConnectTimeout=8 "$UBU_HOST" "docker rm -f $id" 2>/dev/null \
      || log "warn: rm $id failed"
  done
  if [[ -z "$(running_tasks_human | grep -E "Running|Starting" || true)" ]] || ! host_port_ok || ! health_ok; then
    log "service update --force --update-order start-first $SVC"
    docker --context "$MGR_CTX" service update --force --update-order start-first --no-resolve-image "$SVC" \
      >/dev/null 2>&1 || log "ERROR: service update failed"
  fi
  local i
  for i in $(seq 1 18); do
    sleep 5
    if host_port_ok && health_ok; then
      log "REPAIR ok after $((i*5))s"
      return 0
    fi
  done
  log "REPAIR timeout: port/health still bad"
  return 1
}

status() {
  echo "running_tasks:"
  running_tasks_human || echo "(none)"
  echo -n "host_port_${PORT}: "; host_port_ok && echo ok || echo FAIL
  echo -n "local_health: "; health_ok && echo 200 || echo FAIL
  echo "up_containers (cid tid):"
  list_up_containers || echo "(none)"
  echo "orphan_candidates:"
  list_orphan_ids || echo "(none)"
}

case "${1:-check}" in
  status) status ;;
  repair) repair ;;
  check)
    if needs_repair; then
      repair
    fi
    ;;
  *)
    echo "用法: $0 check|repair|status" >&2
    exit 2
    ;;
esac
