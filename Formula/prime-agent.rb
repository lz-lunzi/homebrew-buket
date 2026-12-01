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
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.6/prime-agent-0.10.6-darwin-arm64.tar.gz"
      sha256 "26f7ba7c09745b0b78ed87caea5790113cf3a39271e2fb0a0a6097f6faeb7ab9"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.6/prime-agent-0.10.6-darwin-x64.tar.gz"
      sha256 "afa6b579aade6a046b659e26affa95a996516f16368bbf310bd5f2838e35f062"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.6/prime-agent-0.10.6-linux-arm64.tar.gz"
      sha256 "5e92a8d436644ba225981b6e5c3739a064b4f92a60c44662ec8f742592645afa"
    end
    on_intel do
      url "https://github.com/PrimeIntellect-ai/prime-agent/releases/download/v0.10.6/prime-agent-0.10.6-linux-x64.tar.gz"
      sha256 "1e68d083495e19c1294a8d5c85ff6e5671c93c51ff9270260dc274ceae7b51a9"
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
