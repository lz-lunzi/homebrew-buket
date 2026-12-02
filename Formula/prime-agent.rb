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
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.7/prime-agent-0.10.7-darwin-arm64.tar.gz"
      sha256 "704e23ec7d18336b1e7bf581f7b6445d34f7c80ad91a5690e58f5353f3f07f64"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.7/prime-agent-0.10.7-darwin-x64.tar.gz"
      sha256 "81067d60469593395e73ad17ef64292cab736db676f932ddfb1bcd3e8f672c76"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.7/prime-agent-0.10.7-linux-arm64.tar.gz"
      sha256 "2fdaff57954552d3d638b6ca5fc832af7b336aed1b34a680758844cf93203167"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.7/prime-agent-0.10.7-linux-x64.tar.gz"
      sha256 "a14141f82aebc88c98f0bc9c78a3def758c5c9d8851acdddcacae1ea337bd600"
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
