#!/bin/sh
set -e

PLUGIN_DIR=/app/node_modules/@memtensor/memos-local-plugin
DATA_DIR=/app/data

mkdir -p "$DATA_DIR"

# config.yaml 由 compose 挂载生成，缺省时从模板落地
if [ ! -f "$DATA_DIR/config.yaml" ]; then
  echo "run.sh: no config.yaml mounted, copying default template"
  cp "$PLUGIN_DIR/templates/config.openclaw.yaml" "$DATA_DIR/config.yaml"
fi

# MEMOS_HOME 指向挂载目录，SQLite/config/技能全持久化
export MEMOS_HOME="$DATA_DIR"
export MEMOS_CONFIG_FILE="$DATA_DIR/config.yaml"
export HF_ENDPOINT=https://hf-mirror.com

cd "$PLUGIN_DIR"
exec node /app/node_modules/tsx/dist/cli.mjs bridge.cts --agent=openclaw --daemon
