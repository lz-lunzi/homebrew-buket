#!/usr/bin/env bash
# 检测 Homebrew 已装 formula 的 bin 入口是否被「野文件」占住（shadow）。
#
# 背景：brew 以当前用户运行、必须能写 <prefix>/bin，任何手工 cp / 安装器都能
# 往里塞可执行文件。brew 遇到冲突只打一行 warning 就跳过 link，但 keg 仍算
# 「已安装」——于是 `brew upgrade` 报 already installed，命令行跑的却是旧副本。
# 本脚本把 brew 被动的 caveats 变成主动、可持续的检测。
#
# 用法：
#   bash scripts/brew-bin-audit.sh            # 全量报告
#   bash scripts/brew-bin-audit.sh --quiet    # 静默，仅有 ERROR 时输出（供 guard 调用）
#
# 判定（只认 Cellar 里真实存在的入口，零误报）：
#   <prefix>/bin/<name> 是普通文件而非 symlink，且 Cellar 里存在同名 bin/sbin 入口
#   → SHADOW，brew 的链接被占住。指向 Cellar / Caskroom / Applications /
#   node_modules 的 symlink 都是合法链接，不报。
# 不覆盖：野文件本身是 symlink、或 Cellar 里没有同名入口（那是非 brew 软件，
#   归 AGENTS.md「禁止第二份副本」规则管，不会造成版本错乱）。

set -uo pipefail

quiet=0
[ "${1:-}" = "--quiet" ] && quiet=1

brew_bin="$(command -v brew 2>/dev/null || true)"
[ -n "$brew_bin" ] || exit 0
prefix="$(cd "$(dirname "$brew_bin")/.." && pwd)"
bin="$prefix/bin"
cellar="$prefix/Cellar"
[ -d "$cellar" ] || exit 0

# 被普通文件占住的 brew 入口（Cellar 有提供、bin 下是普通文件）
shadowed="$(for f in "$cellar"/*/*/bin/* "$cellar"/*/*/sbin/*; do
  [ -e "$f" ] || continue
  n="${f##*/}"
  t="$bin/$n"
  [ -e "$t" ] || continue      # 未链接（keg-only / 主动 unlink）不算问题
  [ -L "$t" ] && continue      # symlink = 正常链接
  printf '%s\n' "$n"
done | sort -u)"

if [ -n "$shadowed" ]; then
  echo "brew-bin-audit: 发现 brew 链接被野文件占住（命令跑的不是 brew 版本）：" >&2
  while IFS= read -r n; do
    printf '  %s -> %s 是普通文件，不是 brew symlink\n' "$n" "$bin/$n" >&2
  done <<< "$shadowed"
  echo "修复（先 dry-run 看会删什么）：" >&2
  echo "  brew link --overwrite <formula> --dry-run && brew link --overwrite <formula>" >&2
  echo "反查属主：brew list --formula | 配合 brew list <formula>" >&2
  exit 1
fi

if [ "$quiet" = 0 ]; then
  echo "brew-bin-audit: OK — $bin 下没有被野文件占住的 brew 入口。"
  # 顺带列出 bin 里其它普通文件（brew 自身除外），仅供知晓，不判错
  others="$(for f in "$bin"/*; do
    [ -L "$f" ] && continue      # -f 会跟随 symlink，先排除
    [ -f "$f" ] || continue
    n="${f##*/}"
    [ "$n" = "brew" ] && continue
    printf '%s\n' "$n"
  done | sort -u)"
  if [ -n "$others" ]; then
    echo "bin 下其它非 symlink 文件（不是 brew 链接，若非预期请核查）："
    while IFS= read -r n; do printf '  %s\n' "$n"; done <<< "$others"
  fi
fi
exit 0
