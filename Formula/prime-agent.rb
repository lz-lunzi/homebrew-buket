class PrimeAgent < Formula
  desc "Self-improving RLM agent for coding workflows and long-running autonomous tasks"
  homepage "https://github.com/PrimeIntellect-ai/prime-agent"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  # 自包含二进制（Bun 编译，内置 Python runtime），无需 node。
  # linux-x64 有 baseline 变体；formula 取标准版。
  on_macos do
    on_arm do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.8/prime-agent-0.10.8-darwin-arm64.tar.gz"
      sha256 "3091c720f4bb32bcc61f501496fb08dc4470b1aaf0e2bffa3dc3016db23d4e58"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.8/prime-agent-0.10.8-darwin-x64.tar.gz"
      sha256 "0c3296105f5deb00a081968543798128072f9ece0a71133f06a99688981d658e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.8/prime-agent-0.10.8-linux-arm64.tar.gz"
      sha256 "e056bb9087de7bfcea778fce9aed29c527e9a3d9cfa917356aafa867fc6560c9"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.8/prime-agent-0.10.8-linux-x64.tar.gz"
      sha256 "4d0ef734295b92b0929178862f549224ef8ad951f87f03fdae69a65ac893da56"
    end
  end

  def install
    # tarball 内含 runtime/skills/docs 等资源目录，二进制相对自身路径解析，
    # 整体装进 libexec，bin 只放入口 symlink。
    libexec.install Dir["*"]
    bin.install_symlink libexec/"prime-agent"
  end

  def caveats
    <<~EOS
      Prime Agent — self-improving RLM agent.

      快速开始:
        prime-agent --help

      首次启动后运行 /login 选择订阅或 API-key provider。

      文档: https://github.com/PrimeIntellect-ai/prime-agent/blob/main/packages/coding-agent/docs/quickstart.md
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/prime-agent --version")
  end
end
