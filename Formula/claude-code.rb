class ClaudeCode < Formula
  desc "Anthropic's agentic coding tool for the terminal"
  homepage "https://claude.com/product/claude-code"
  url "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/2.1.296/linux-x64/claude"
  version "2.1.296"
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
      url "https://storage.googleapis.com/claude-code-dist-86c565f3-f756-42ad-8dfa-d59b1c096819/claude-code-releases/2.1.296/linux-arm64/claude"
      sha256 "f1f6e96e0d8342b9dbf41d7e88255397a6a52ce3d8736ad6a4c6b59c9b62fefa"
    end
  end

  def install
    bin.install "claude"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/claude --version")
  end
end
