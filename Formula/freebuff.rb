class Freebuff < Formula
  desc "World's strongest free coding agent"
  homepage "https://freebuff.com"

  # GitHub release assets time out on mainland-China networks, so a GitHub
  # proxy mirror is the primary source. The fallbacks use GitHub's
  # version-less "latest/download" URL, which always serves the current
  # release asset and needs no updates when bumping.
  # Explicit version: URL-based inference reads the "64" in "arm64" instead.
  version "0.2.34"

  on_macos do
    on_arm do
      url "https://ghfast.top/https://github.com/CodebuffAI/codebuff-community/releases/download/freebuff-v0.2.34/freebuff-darwin-arm64.tar.gz"
      mirror "https://gh-proxy.com/https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-darwin-arm64.tar.gz"
      mirror "https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-darwin-arm64.tar.gz"
      sha256 "4af7a5edbf4dd8190043e43ea4d195fdefd10c92a416b574dbb3f555b004fdf3"
    end
  end
  on_linux do
    on_intel do
      url "https://ghfast.top/https://github.com/CodebuffAI/codebuff-community/releases/download/freebuff-v0.2.34/freebuff-linux-x64.tar.gz"
      mirror "https://gh-proxy.com/https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-linux-x64.tar.gz"
      mirror "https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-linux-x64.tar.gz"
      sha256 "5d9f18b5a56ac80e457547ca3859766a28fd8ddd32c396492f2cdb28b92507e2"
    end
  end

  # The upstream npm package is only a wrapper that downloads this same
  # release binary on first run; this tap targets darwin-arm64 and linux-x64.
  livecheck do
    url "https://registry.npmjs.org/freebuff/latest"
    regex(/"version":\s*"?\d+(?:\.\d+)+"?/i)
  end

  def install
    bin.install "freebuff"
    # The binary resolves tree-sitter.wasm next to its own executable path.
    bin.install "tree-sitter.wasm"
  end

  def caveats
    <<~EOS
      freebuff ships the self-contained release binary directly, so there is
      no first-run download from github.com (which times out on many CN
      networks) and no Node dependency. Version is managed by Homebrew:

        brew upgrade freebuff
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/freebuff --version")
  end
end
