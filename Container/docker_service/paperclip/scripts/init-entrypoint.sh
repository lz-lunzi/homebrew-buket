#!/bin/bash
set -e

echo "[init] Installing pi-coding-agent..."
npm install -g @earendil-works/pi-coding-agent 2>/dev/null || echo "[init] Warning: pi-coding-agent install failed, continuing..."

# =============================================================================
# Build plugins (if not already built)
# =============================================================================
PLUGINS_DIR="/app/packages/plugins"
for plugin_dir in "$PLUGINS_DIR"/plugin-*/; do
    if [ -d "$plugin_dir" ] && [ ! -d "$plugin_dir/dist" ]; then
        plugin_name=$(basename "$plugin_dir")
        echo "[init] Building plugin: $plugin_name..."
        cd "$plugin_dir"
        pnpm build 2>/dev/null || echo "[init] Warning: Failed to build $plugin_name"
        cd - > /dev/null
    fi
done

# =============================================================================
# Configure all agents with custom API endpoints
# =============================================================================

# Pi Agent Configuration
PI_CONFIG_DIR="/paperclip/.pi/agent"
if [ -f "/pi-models.json" ]; then
    echo "[init] Configuring Pi agent..."
    mkdir -p "$PI_CONFIG_DIR"
    cp /pi-models.json "$PI_CONFIG_DIR/models.json"
fi

# Codex Configuration
CODEX_CONFIG_DIR="/paperclip/.codex"
if [ -f "/codex-config.toml" ]; then
    echo "[init] Configuring Codex agent..."
    mkdir -p "$CODEX_CONFIG_DIR"
    cp /codex-config.toml "$CODEX_CONFIG_DIR/config.toml"
fi

# OpenCode cache directory
mkdir -p /paperclip/.cache/opencode

# Fix permissions for all agent directories
echo "[init] Fixing permissions..."
chown -R node:node /paperclip/.pi/ 2>/dev/null || true
chown -R node:node /paperclip/.codex/ 2>/dev/null || true
chown -R node:node /paperclip/.cache/ 2>/dev/null || true

echo "[init] Claude Code configured via ANTHROPIC_BASE_URL"
echo "[init] Gemini CLI configured via GEMINI_API_KEY"
echo "[init] OpenCode configured via environment variables"

echo "[init] All agents configured"
echo "[init] Starting paperclip server..."
exec /usr/local/bin/docker-entrypoint.sh "$@"
