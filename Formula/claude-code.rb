class ClaudeCode < Formula
  desc "Anthropic's agentic coding tool for the terminal"
  homepage "https://claude.com/product/claude-code"
  url "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/2.1.296/linux-x64/claude"
  version "2.1.340"
  sha256 "24972e3bc859fab2b46ed4c1e51f7d6130f06d3bd550811a114640de3370d0de"
  license :cannot_represent

  livecheck do
    url "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/latest"
    regex(/(\d+(?:\.\d+)+)/i)
  end

  depends_on :linux

  # 官方仅分发预编译二进制；顶层给 x86_64，ARM 在 on_linux/on_arm 中覆盖。
  on_linux do
    on_arm do
      url "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/2.1.340/linux-arm64/claude"
      sha256 "1b4d58966e975d11ad2c7d93ff9bb534d827ebe6ea0e14567089e45804a8fb2a"
    end
  end

  def install
    bin.install "claude"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/claude --version")
  end
end
