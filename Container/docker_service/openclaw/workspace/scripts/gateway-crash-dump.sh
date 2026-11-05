#!/bin/sh
# Gateway crash/restart dump script
# Called by heartbeat to capture pre-restart state
DUMP_DIR="/tmp/gateway-crash"
mkdir -p "$DUMP_DIR"
TS=$(date +%Y%m%d-%H%M%S)
OUT="$DUMP_DIR/crash-$TS.log"
{
  echo "=== Gateway Crash Dump $TS ==="
  echo "--- memory.events ---"
  cat /sys/fs/cgroup/memory.events 2>/dev/null
  echo "--- memory.current ---"
  cat /sys/fs/cgroup/memory.current 2>/dev/null
  echo "--- memory.max ---"
  cat /sys/fs/cgroup/memory.max 2>/dev/null
  echo "--- uptime ---"
  uptime
  echo "--- free ---"
  free -h
  echo "--- gateway process ---"
  ps aux | grep -E "node.*gateway" | grep -v grep
  echo "=== End Dump ==="
} > "$OUT" 2>&1
echo "$OUT"
