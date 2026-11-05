#!/usr/bin/env bash
# openclaw 临时/缓存清理：删除 config/tmp 与 config/cache 中 7 天前的文件
# 用法：./scripts/cleanup-tmp.sh [--dry-run]
set -euo pipefail
DIR="$(cd "$(dirname "$0")/.." && pwd)"
DRY="${1:-}"
for sub in tmp cache; do
  target="$DIR/config/$sub"
  [ -d "$target" ] || continue
  if [ "$DRY" = "--dry-run" ]; then
    echo "[dry-run] $target 可清理（7 天前）："
    find "$target" -type f -mtime +7 -print0 | xargs -0 du -ch 2>/dev/null | tail -1
  else
    find "$target" -type f -mtime +7 -delete
    find "$target" -type d -empty -mtime +7 -delete
    echo "已清理 $target"
  fi
done
