class Freebuff < Formula
  desc "World's strongest free coding agent"
  homepage "https://freebuff.com"

  # GitHub release assets time out on mainland-China networks, so a GitHub
  # proxy mirror is the primary source. The fallbacks use GitHub's
  # version-less "latest/download" URL, which always serves the current
  # release asset and needs no updates when bumping.
  # Explicit version: URL-based inference reads the "64" in "arm64" instead.
  version "1.0.689"

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://ghfast.top/https://github.com/CodebuffAI/codebuff-community/releases/download/v1.0.689/codebuff-linux-x64.tar.gz"
  sha256 "2a152ddaf5901906422fef0ef365c636e6a44079fe9fae26d3d6561efba8f287"

  on_macos do
    on_arm do
      url "https://ghfast.top/https://github.com/CodebuffAI/codebuff-community/releases/download/v1.0.689/codebuff-darwin-arm64.tar.gz"
      mirror "https://gh-proxy.com/https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-darwin-arm64.tar.gz"
      mirror "https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-darwin-arm64.tar.gz"
      sha256 "9153c0a46b3d22d9a0ae434c86d3fc2fdae47197bff673ffddf02bdf0363ec2e"
    end
  end
  on_linux do
    on_intel do
      url "https://ghfast.top/https://github.com/CodebuffAI/codebuff-community/releases/download/freebuff-v0.2.36/freebuff-linux-x64.tar.gz"
      mirror "https://gh-proxy.com/https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-linux-x64.tar.gz"
      mirror "https://github.com/CodebuffAI/codebuff-community/releases/latest/download/freebuff-linux-x64.tar.gz"
      sha256 "672d66c3444f7469cc21b9c8a1c2c06c09676ca8f6a1771568282575a445a695"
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
