#!/bin/sh
# Gateway crash logger - 重启前 dump 诊断信息
# 用法: 在 entrypoint 中包裹 gateway 启动命令
LOGDIR=/tmp/gateway-crash-logs
mkdir -p "$LOGDIR"
TS=$(date +%Y%m%d-%H%M%S)
LOG="$LOGDIR/crash-$TS.log"

echo "=== Gateway Crash Log $TS ===" > "$LOG"
echo "--- exit code: $? ---" >> "$LOG"
echo "--- memory.events ---" >> "$LOG"
cat /sys/fs/cgroup/memory.events >> "$LOG" 2>&1
echo "--- memory.current ---" >> "$LOG"
cat /sys/fs/cgroup/memory.current >> "$LOG" 2>&1
echo "--- memory.max ---" >> "$LOG"
cat /sys/fs/cgroup/memory.max >> "$LOG" 2>&1
echo "--- dmesg tail (if accessible) ---" >> "$LOG"
dmesg 2>/dev/null | tail -20 >> "$LOG"
echo "--- process tree ---" >> "$LOG"
ps aux >> "$LOG" 2>&1
echo "--- uptime ---" >> "$LOG"
uptime >> "$LOG" 2>&1

# 只保留最近 20 个日志
ls -t "$LOGDIR"/crash-*.log 2>/dev/null | tail -n +21 | xargs rm -f 2>/dev/null
