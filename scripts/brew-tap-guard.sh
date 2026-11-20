#!/usr/bin/env bash
# Homebrew tap 白名单守门脚本。
#
# 用法（zsh/bash）：在 shell 配置里 source 本文件，例如：
#   source "$HOME/Code/homebrew-buket/scripts/brew-tap-guard.sh"
#
# 效果：包装 `brew` 函数，`brew tap` 只放行 lz-lunzi/buket，
# 其他用户/仓库一律拒绝添加；其余 brew 子命令原样透传。
# 另外在每次变更类子命令后 + 每次载入本文件时，跑一次
# scripts/brew-bin-audit.sh，检查 <prefix>/bin 是否被手工二进制占住。
#
# 注意（这是第一道闸，只约束当前 shell）：
#   - 用 `command brew tap ...` 或直接调用 /opt/homebrew/bin/brew 可绕过。
#   - 第二道闸是 Homebrew 自身的 trust.json（~/.homebrew/trust.json）：
#     未列入 trustedtaps/trustedformulae 的第三方 tap 公式不会被加载。
#     本仓只信任 lz-lunzi/buket。
#   - 绝对路径调用 brew、或非交互 shell 不经过本包装；下一次开终端/跑 brew
#     时仍会被载入自检抓到。

BREW_ALLOWED_TAP="lz-lunzi/buket"
BREW_ALLOWED_TAP_REPO="lz-lunzi/homebrew-buket"

# 变更后自检：brew 是唯一维护者。若 <prefix>/bin 被手工塞了同名二进制，
# brew 只会跳过 link、keg 仍算装好，结果 `brew upgrade` 报 already installed
# 而命令跑的是旧副本。同目录的 brew-bin-audit.sh --quiet 无问题时不输出。
_brew_guard_src="${BASH_SOURCE:-$0}"
_brew_guard_dir="$(cd "$(dirname "$_brew_guard_src")" && pwd)"

_brew_bin_audit() {
  [ -n "$_brew_guard_dir" ] || return 0
  local s="$_brew_guard_dir/brew-bin-audit.sh"
  [ -f "$s" ] && bash "$s" --quiet
  return 0
}

_brew_run() {
  command brew "$@"
  local rc=$?
  case "${1:-}" in
    install|upgrade|reinstall|link|unlink|tap|switch) _brew_bin_audit ;;
  esac
  return "$rc"
}

brew() {
  if [ "$1" = "tap" ]; then
    shift
    _brew_tap_target=""
    for _brew_arg in "$@"; do
      case "$_brew_arg" in
        -*) ;;                    # 跳过 --force/--custom-remote 等选项
        *) _brew_tap_target="$_brew_arg"; break ;;
      esac
    done
    unset _brew_arg

    if [ -z "$_brew_tap_target" ]; then
      _brew_run tap                 # 无参数 = 列出已装 tap，放行
      return $?
    fi

    if [ "$_brew_tap_target" != "$BREW_ALLOWED_TAP" ] &&
       [ "$_brew_tap_target" != "$BREW_ALLOWED_TAP_REPO" ]; then
      printf 'brew tap: 已禁用第三方 tap，仅允许 %s（拒绝: %s）\n' \
        "$BREW_ALLOWED_TAP_REPO" "$_brew_tap_target" >&2
      unset _brew_tap_target
      return 1
    fi

    unset _brew_tap_target
    _brew_run tap "$@"
    return $?
  fi

  _brew_run "$@"
}

# 载入即自检一次（--quiet：无问题不输出）
_brew_bin_audit