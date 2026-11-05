#!/bin/bash
# failover.sh — jfs-ol 存储关键件 Mac 兜底切换（2026-10-10）
# 用法:
#   failover.sh status           查看主从/挂载/冷备状态
#   failover.sh to-mac           ubuntu 故障 → 切 Mac 本机（redis 提主 + standby openlist + 本地挂载）
#   failover.sh failback         ubuntu 恢复 → 反向同步数据回 ubuntu，切回常态
#   failover.sh sync-openlist    立即冷备 openlist data（cron 每 30 分钟自动跑一次）
set -euo pipefail
# cron 环境无用户 PATH，显式补齐（docker/rsync/ssh）
export PATH="/usr/local/bin:/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
UBU_HOST="zhangliu@100.82.246.114"
UBU_REDIS="6390"            # ubuntu 宿主发布端口
MAC_TS_IP="100.123.159.113" # Mac Tailscale IP（2026-10-24 TS 换号后）

cmd="${1:-status}"
# redis 有 requirepass（主从同一密码）：从 Mac replica 容器启动参数读，不入库
REDIS_PW="$(docker inspect jfs-redis-replica --format '{{json .Config.Cmd}}' 2>/dev/null \
  | python3 -c 'import json,sys;c=json.load(sys.stdin);print(c[c.index("--requirepass")+1])' 2>/dev/null || true)"
rcli_mac() { docker exec -e REDISCLI_AUTH="$REDIS_PW" jfs-redis-replica redis-cli "$@"; }
rcli_ubu() { ssh "$UBU_HOST" "REDISCLI_AUTH='$REDIS_PW' redis-cli -p $UBU_REDIS $*"; }

status() {
  echo "== Mac redis replica =="
  rcli_mac info replication 2>/dev/null | grep -E 'role|master_host|master_link_status' || echo "replica 容器未运行"
  echo "== Mac jfs-ol 挂载 =="
  docker ps --filter name=jfs-ol-mount-mac --format '{{.Status}}' | head -1
  docker run --rm -v /docker-data/jfs-ol:/d alpine ls /d 2>/dev/null | head -3
  echo "== openlist 冷备时间 =="
  ls -l "$DIR/openlist-standby/data/data.db" 2>/dev/null || echo "无冷备"
}

to_mac() {
  echo "!! 切换前请人工确认 ubuntu 已故障（redis/整机不可达）"
  read -r -p "输入 yes 继续: " ok; [[ "$ok" == "yes" ]] || exit 1
  echo "== 1. 提升本机 redis replica 为主 =="
  rcli_mac replicaof no one
  rcli_mac info replication | grep -E 'role|master'
  echo "== 2. 启动 standby openlist + 本地挂载 =="
  docker compose -f "$DIR/docker-compose.mac.yml" rm -sf jfs-ol-mount >/dev/null 2>&1 || true
  docker compose -f "$DIR/docker-compose.mac.yml" --profile failover up -d openlist-standby jfs-ol-mount-local
  echo "== 3. 验证 =="
  sleep 12
  docker compose -f "$DIR/docker-compose.mac.yml" --profile failover ps
  docker run --rm -v /docker-data/jfs-ol:/d alpine sh -c 'touch /d/.failover-check && rm /d/.failover-check' && echo "挂载读写 OK"
  echo "完成：Mac 本机承载 jfs-ol 元数据+数据网关。swarm 服务会自动漂到 Mac（P0 约束组）。"
}

failback() {
  # 2026-10-13 起 ubuntu 侧 redis 是 swarm 栈 juicefs_jfs-redis（无固定容器名），改走宿主 redis-cli
  # （ingress 6390 在 127.0.0.1/TS IP 均可达）；回滚态 compose 容器同样是宿主 6390，命令不变
  echo "!! 前提：ubuntu 已恢复且 redis 已起（swarm 栈 juicefs_jfs-redis）"
  echo "== 1. ubuntu redis 反向挂从（从 Mac 同步新数据）=="
  rcli_ubu replicaof "$MAC_TS_IP" "$UBU_REDIS"
  echo "== 2. 等待同步完成 =="
  for i in $(seq 1 60); do
    s="$(rcli_ubu info replication | grep -E 'master_sync_in_progress|master_link_status' | tr '\n' ' ')"
    echo "  [$i] $s"
    [[ "$s" == *"master_sync_in_progress:0"* && "$s" == *"master_link_status:up"* ]] && break
    sleep 5
  done
  echo "== 3. ubuntu 提回主，Mac 挂回从 =="
  rcli_ubu replicaof no one
  rcli_mac replicaof 100.82.246.114 6390
  echo "== 4. Mac 挂载切回常态（连 ubuntu），停 standby =="
  docker compose -f "$DIR/docker-compose.mac.yml" --profile failover rm -sf jfs-ol-mount-local openlist-standby >/dev/null 2>&1 || true
  docker compose -f "$DIR/docker-compose.mac.yml" up -d jfs-ol-mount
  sleep 10
  docker run --rm -v /docker-data/jfs-ol:/d alpine ls /d | head -3
  echo "完成：已切回 ubuntu 主。请把 swarm 服务调回 ubuntu（docker node update --availability active ubuntu）。"
}

sync_openlist() {
  mkdir -p "$DIR/openlist-standby/data"
  # log/ 为 root 属主读不了且无备份价值；关键是 data.db + config.json（token）
  rsync -az --delete --exclude 'log/' "$UBU_HOST":/docker-data/openlist/data/ "$DIR/openlist-standby/data/"
  touch "$DIR/openlist-standby/.last-sync"
  echo "openlist 冷备完成: $(date '+%F %T')"
}

case "$cmd" in
  status) status ;;
  to-mac) to_mac ;;
  failback) failback ;;
  sync-openlist) sync_openlist ;;
  *) echo "用法: $0 status|to-mac|failback|sync-openlist" >&2; exit 1 ;;
esac
