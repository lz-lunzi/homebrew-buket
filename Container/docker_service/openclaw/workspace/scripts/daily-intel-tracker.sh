#!/bin/bash
# daily-intel-tracker.sh - 每日情报追踪主入口
# 今日日期：$(date +%Y-%m-%d)
# 今日星期：$(date +%A)

TODAY=$(date +%Y-%m-%d)
WEEKDAY=$(date +%u)  # 1=Monday, 7=Sunday
MEMORY_DIR="/home/node/.openclaw/workspace/memory/knowledge"

echo "[INFO] 开始每日情报追踪 - $TODAY 星期$WEEKDAY"

# 创建今日归档目录
TODAY_DIR="$MEMORY_DIR/daily-intel/$TODAY"
mkdir -p "$TODAY_DIR"

# 模块列表（按可视化优先）
# 1.OpenRouter 2.Agent指挥中心 3.GitHub Trending 4.HN 5.YC 6.Codesota 7.npm 8.CodeAgent 9.通用Agent 10.协作平台 11.记忆系统 12.DreamCycle 13.Trendshift 14.具身智能 15.Awesome精选 16.OPC情报 19.80aj

# 检查必要工具
command -v openclaw >/dev/null 2>&1 || { echo "[ERROR] 需要 openclaw CLI"; exit 1; }
command -v node >/dev/null 2>&1 || { echo "[ERROR] 需要 node"; exit 1; }

echo "[INFO] 开始执行模块..."

# 模块1: OpenRouter App排行榜
if [ -f "$MEMORY_DIR/daily-intel/run-openrouter.sh" ]; then
    echo "[模块1] OpenRouter..."
    bash "$MEMORY_DIR/daily-intel/run-openrouter.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块2: Agent指挥中心
if [ -f "$MEMORY_DIR/daily-intel/run-agent-command-center.sh" ]; then
    echo "[模块2] Agent指挥中心..."
    bash "$MEMORY_DIR/daily-intel/run-agent-command-center.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块3: GitHub Trending
if [ -f "$MEMORY_DIR/daily-intel/run-github-trending.sh" ]; then
    echo "[模块3] GitHub Trending..."
    bash "$MEMORY_DIR/daily-intel/run-github-trending.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块4: Hacker News
if [ -f "$MEMORY_DIR/daily-intel/run-hn.sh" ]; then
    echo "[模块4] Hacker News..."
    bash "$MEMORY_DIR/daily-intel/run-hn.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块5: YC动态
if [ -f "$MEMORY_DIR/daily-intel/run-yc.sh" ]; then
    echo "[模块5] YC动态..."
    bash "$MEMORY_DIR/daily-intel/run-yc.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块6: Codesota
if [ -f "$MEMORY_DIR/daily-intel/run-codesota.sh" ]; then
    echo "[模块6] Codesota..."
    bash "$MEMORY_DIR/daily-intel/run-codesota.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块7: npm下载量
if [ -f "$MEMORY_DIR/daily-intel/run-npm.sh" ]; then
    echo "[模块7] npm下载量..."
    bash "$MEMORY_DIR/daily-intel/run-npm.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块8-9: Agent深度追踪
if [ -f "$MEMORY_DIR/daily-intel/run-agent-trail.sh" ]; then
    echo "[模块8+9] CodeAgent/通用Agent..."
    bash "$MEMORY_DIR/daily-intel/run-agent-trail.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块10: Agent协作平台
if [ -f "$MEMORY_DIR/daily-intel/run-agent-collab.sh" ]; then
    echo "[模块10] Agent协作平台..."
    bash "$MEMORY_DIR/daily-intel/run-agent-collab.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块11: 记忆操作系统
if [ -f "$MEMORY_DIR/daily-intel/run-memory-os.sh" ]; then
    echo "[模块11] 记忆操作系统..."
    bash "$MEMORY_DIR/daily-intel/run-memory-os.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块12: Dream Cycle
if [ -f "$MEMORY_DIR/daily-intel/run-dream-cycle.sh" ]; then
    echo "[模块12] Dream Cycle..."
    bash "$MEMORY_DIR/daily-intel/run-dream-cycle.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块13-16: 高度浓缩模块
if [ -f "$MEMORY_DIR/daily-intel/run-quick-hitters.sh" ]; then
    echo "[模块13-16] 高度浓缩..."
    bash "$MEMORY_DIR/daily-intel/run-quick-hitters.sh" "$TODAY" "$TODAY_DIR"
fi

# 模块19: 80aj
if [ -f "$MEMORY_DIR/daily-intel/run-80aj.sh" ]; then
    echo "[模块19] 80aj..."
    bash "$MEMORY_DIR/daily-intel/run-80aj.sh" "$TODAY" "$TODAY_DIR"
fi

# 每月1日额外模块
if [ "$(date +%d)" = "01" ]; then
    echo "[模块17-18] 月度模块..."
    if [ -f "$MEMORY_DIR/daily-intel/run-monthly.sh" ]; then
        bash "$MEMORY_DIR/daily-intel/run-monthly.sh" "$TODAY" "$TODAY_DIR"
    fi
fi

echo "[INFO] 完成 - $TODAY"
