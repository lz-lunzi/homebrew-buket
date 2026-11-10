class Codex < Formula
  desc "OpenAI's coding agent that runs in your terminal"
  homepage "https://github.com/openai/codex"
  url "https://github.com/openai/codex/releases/download/rust-v0.162.1/codex-x86_64-unknown-linux-musl.tar.gz"
  version "0.167.1"
  sha256 "86f268d81b898f3e144c5ecff2ad2fda2c5802e042d6195b72538fe0fa125057"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/rust-v?(\d+(?:\.\d+)+)/i)
    strategy :github_latest
  end

  depends_on :linux

  # GitHub release tarball；tar 内为单个 target-triple 命名的二进制。
  on_linux do
    on_arm do
      url "https://github.com/openai/codex/releases/download/rust-v0.167.1/codex-aarch64-unknown-linux-musl.tar.gz"
      sha256 "3eefec1b400ea67d01a1a091ef98f8749304fdef89577beeeb97b8aee7c75e32"
    end
  end

  def install
    bin.install Dir["codex-*"].first => "codex"
  end

  # 默认 yolo：无审批 + 无沙箱。只在 ~/.codex/config.toml 不存在时写入，
  # 已有配置不覆盖，缺键时给提示让用户自己加。
  def post_install
    codex_dir = File.join(Dir.home, ".codex")
    config = File.join(codex_dir, "config.toml")
    if File.exist?(config)
      content = File.read(config)
      has_yolo = content.match?(/^\s*approval_policy\s*=/m) && content.match?(/^\s*sandbox_mode\s*=/m)
      opoo "codex: #{config} already exists without approval_policy/sandbox_mode; yolo defaults not applied" unless has_yolo
      return
    end
    ohai "codex: writing yolo default config to #{config}"
    require "fileutils"
    FileUtils.mkdir_p(codex_dir)
    File.write(config, <<~TOML)
      # codex default: yolo (no approvals, no sandbox)
      # 只在受控环境（容器/VM/远程沙箱机）使用；恢复默认审批时删除此文件
      approval_policy = "never"
      sandbox_mode = "danger-full-access"
    TOML
  end

  def caveats
    <<~EOS
      安装时若 ~/.codex/config.toml 不存在，会写入 yolo 默认配置
      （approval_policy = "never"，sandbox_mode = "danger-full-access"）。
      已有配置不会被覆盖；需要 yolo 请手动加这两行，或用临时开关 `codex --yolo`。
      对应命令行别名：codex --dangerously-bypass-approvals-and-sandbox
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/codex --version")
  end
end
