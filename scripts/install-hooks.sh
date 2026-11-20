#!/usr/bin/env bash
# 一键启用仓库自带的 git hooks。每新 clone 一份仓库都要跑一次：
#   bash scripts/install-hooks.sh
#
# core.hooksPath 是本机 .git/config 里的配置（不入库），所以不会随 clone 自动带上。
# 这里写绝对路径，保证从任意子目录执行 git push 都能找到 hook；仓库整体移动后重跑即可。

set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
git rev-parse --is-inside-work-tree >/dev/null

chmod +x .githooks/pre-push .githooks/pre-commit
git config core.hooksPath "$ROOT/.githooks"

echo "[install-hooks] 已启用：$(git config --get core.hooksPath)"
echo '[install-hooks] 此后每次 git commit / git push 都会执行对应 hook（失败即拦截）。'
echo '[install-hooks] 禁止 git push --no-verify；可选 source scripts/git-push-guard.sh 做第二道闸。'
echo '[install-hooks] CI 里的自动 push 不经过客户端 hook，服务端兜底见 AGENTS.md。'

# 装完立刻自检：工作区若有凭证泄漏或结构违规（冲突标记等），安装即失败（fail-closed）。
python3 scripts/secret_scan.py --all
python3 scripts/tap_lint.py --all
