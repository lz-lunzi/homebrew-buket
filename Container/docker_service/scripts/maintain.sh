#!/bin/bash
# 维护更新脚本：拉取最新镜像 → 重启容器 → 清理旧镜像
# 配合 Paseo 定时任务使用
#
# 特殊处理：
# - cloudflared: 使用 reload.sh 滚动重启（零停机）
# - 其他服务: 标准 pull + up -d

set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$PWD"
LOG="$ROOT/scripts/maintain.log"

echo "========================================" >> "$LOG"
echo "[$(date '+%Y-%m-%d %H:%M:%S')] 维护更新开始" >> "$LOG"

# 排除列表（不需要自动更新的服务）
EXCLUDE=(
  "paseo"        # 由 Paseo 自身管理
  "tailscale"    # 网络层，不需要频繁更新
)

# 需要特殊处理的服务
CLOUDFLARED_DIR="cloudflared"

# 并行拉取所有服务的镜像
echo "[$(date '+%H:%M:%S')] 阶段1: 拉取最新镜像..." | tee -a "$LOG"

for dir in */; do
  svc="${dir%/}"
  # 跳过排除项
  for ex in "${EXCLUDE[@]}"; do
    [[ "$svc" == "$ex" ]] && continue 2
  done
  # 跳过没有 docker-compose.yml 的目录
  [[ -f "$dir/docker-compose.yml" ]] || continue

  echo "  pull: $svc" | tee -a "$LOG"
  (cd "$dir" && { docker compose pull 2>&1 | sed "s/^/  [$svc] /" >> "$LOG"; } || echo "  [$svc] WARNING: pull failed (local build?)" >> "$LOG") &
done

wait
echo "[$(date '+%H:%M:%S')] 阶段1 完成" | tee -a "$LOG"

# 重启所有服务
echo "[$(date '+%H:%M:%S')] 阶段2: 重启容器..." | tee -a "$LOG"

for dir in */; do
  svc="${dir%/}"
  for ex in "${EXCLUDE[@]}"; do
    [[ "$svc" == "$ex" ]] && continue 2
  done
  [[ -f "$dir/docker-compose.yml" ]] || continue

  if [[ "$svc" == "$CLOUDFLARED_DIR" ]]; then
    echo "  restart: $svc (rolling reload)" | tee -a "$LOG"
    (cd "$dir" && bash reload.sh 2>&1 | sed "s/^/  [$svc] /" >> "$LOG") &
  else
    echo "  restart: $svc" | tee -a "$LOG"
    (cd "$dir" && docker compose up -d 2>&1 | sed "s/^/  [$svc] /" >> "$LOG") &
  fi
done

wait
echo "[$(date '+%H:%M:%S')] 阶段2 完成" | tee -a "$LOG"

# 清理旧镜像和缓存
echo "[$(date '+%H:%M:%S')] 阶段3: 清理未使用的镜像和缓存..." | tee -a "$LOG"
docker system prune -af --volumes 2>&1 | tee -a "$LOG"

echo "[$(date '+%H:%M:%S')] 维护更新完成" | tee -a "$LOG"
echo "========================================" >> "$LOG"