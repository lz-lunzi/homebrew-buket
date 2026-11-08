#!/usr/bin/env bash
# 第二道闸（可选，仿 brew-tap-guard.sh）：拦截绕过 pre-push 的写法。
#
# 用法（zsh/bash）：在 shell 配置里 source 本文件，例如：
#   source "$HOME/Code/homebrew-buket/scripts/git-push-guard.sh"
#
# 主闸是 .githooks/pre-push（core.hooksPath 指向它）。但 `git push --no-verify`
# 和 `git -c core.hooksPath=... push` 根本不会加载 hook，只能靠 shell 层拦。
# 其余 git 子命令原样透传。
#
# 注意（第一道闸只约束当前 shell，与 brew-tap-guard.sh 同理）：
#   - `command git push --no-verify` 或写全 /usr/bin/git 路径可绕过。
#   - GIT_CONFIG_COUNT/GIT_CONFIG_KEY_* 环境变量也能绕过 hook，本脚本不覆盖。
#   - 真正不可绕过的强制要靠服务端兜底（CI / pre-receive），见 AGENTS.md。

git() {
  local a has_push=0
  for a in "$@"; do
    [ "$a" = "push" ] && has_push=1
  done

  if [ "$has_push" -eq 1 ]; then
    for a in "$@"; do
      case "$a" in
        --no-verify)
          printf 'git: 已禁用 push --no-verify（推送前敏感信息检查为强制项）\n' >&2
          return 1
          ;;
        core.hooksPath|core.hooksPath=*)
          printf 'git: 已禁用 push 时改写 core.hooksPath（会绕过强制检查）\n' >&2
          return 1
          ;;
      esac
    done
  fi

  command git "$@"
}
