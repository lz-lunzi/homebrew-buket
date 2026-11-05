#!/bin/bash
# Uptime Kuma 磁盘监控推送脚本
# 检查 Mac 磁盘使用率，推送到 Uptime Kuma Push Monitor
# Push Monitor: "Disk Usage (Mac)"，token 见 gitignored scripts/.secrets.env
#
# 每 5 分钟运行一次 (cron)
# 磁盘使用率 > 85% 时推送 FAIL (触发告警)，否则推送 OK

set -euo pipefail

SECRETS="$(dirname "$0")/.secrets.env"
if [ -f "$SECRETS" ]; then . "$SECRETS"; fi   # 提供 KUMA_PUSH_TOKEN
KUMA_URL="http://127.0.0.1:8386/api/push/${KUMA_PUSH_TOKEN:-}"
THRESHOLD=85

# 获取磁盘使用率（去掉 % 符号）
USAGE=$(df -h /System/Volumes/Data | awk 'NR==2 {gsub("%","",$5); print $5}')
# 获取可用空间 GB
AVAIL=$(df -h /System/Volumes/Data | awk 'NR==2 {print $4}')

MSG="Disk: ${USAGE}% used, ${AVAIL} available"

if [ "$USAGE" -ge "$THRESHOLD" ]; then
  # 磁盘满，推送 FAIL
  curl -fsS --get --data-urlencode "msg=${MSG}" --data-urlencode "status=down" "${KUMA_URL}" >/dev/null 2>&1 || true
else
  curl -fsS --get --data-urlencode "msg=${MSG}" --data-urlencode "status=up" "${KUMA_URL}" >/dev/null 2>&1 || true
fi
