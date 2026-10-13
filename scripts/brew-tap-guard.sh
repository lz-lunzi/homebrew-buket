#!/usr/bin/env bash
# Homebrew tap 白名单守门脚本。
#
# 用法（zsh/bash）：在 shell 配置里 source 本文件，例如：
#   source "$HOME/Code/homebrew-buket/scripts/brew-tap-guard.sh"
#
# 效果：包装 `brew` 函数，`brew tap` 只放行 lz-lunzi/buket，
# 其他用户/仓库一律拒绝添加；其余 brew 子命令原样透传。
#
# 注意（这是第一道闸，只约束当前 shell）：
#   - 用 `command brew tap ...` 或直接调用 /opt/homebrew/bin/brew 可绕过。
#   - 第二道闸是 Homebrew 自身的 trust.json（~/.homebrew/trust.json）：
#     未列入 trustedtaps/trustedformulae 的第三方 tap 公式不会被加载。
#     本仓只信任 lz-lunzi/buket。

BREW_ALLOWED_TAP="lz-lunzi/buket"
BREW_ALLOWED_TAP_REPO="lz-lunzi/homebrew-buket"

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
      command brew tap              # 无参数 = 列出已装 tap，放行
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
    command brew tap "$@"
    return $?
  fi

  command brew "$@"
}