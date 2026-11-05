#!/bin/bash
# Auto-cleanup: keep last 3 days of logs and backups
# Runs daily via crontab

set -euo pipefail

BASE="/Users/liu/Code/docker-service"
KEEP_DAYS=3

# ── Omniroute call_logs ──
find "$BASE/omniroute/data/call_logs" -type f -mtime +$KEEP_DAYS -delete
find "$BASE/omniroute/data/call_logs" -type d -empty -delete
echo "omniroute call_logs cleaned"

# ── Omniroute db_backups: keep last 3 ──
cd "$BASE/omniroute/data/db_backups"
ls -1t | tail -n +4 | xargs -r rm -f
echo "omniroute db_backups cleaned"

# ── Omniroute logs ──
find "$BASE/omniroute/logs" -type f -mtime +$KEEP_DAYS -delete
echo "omniroute logs cleaned"

# ── Paperclip instance logs ──
find "$BASE/paperclip/instance/logs" -type f -mtime +$KEEP_DAYS -delete
echo "paperclip logs cleaned"

echo "cleanup done: $(date)"
