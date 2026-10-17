class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.200"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.200/bifrost-v0.0.200-aarch64-apple-darwin.tar.xz"
      sha256 "03a516a38ffe64c0397651198efdee344b411da510eb94da0dd7ff6c4043545a"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.200/bifrost-v0.0.200-x86_64-apple-darwin.tar.xz"
      sha256 "a672d5a0600eaea721e321d2bcf2c2406269c0ded0ae12bfa6fbdcef92aada37"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.200/bifrost-v0.0.200-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "3aababf4cdf330f6cb71d048b1765ca72dc348d519cdd6da4430d1608da12ed3"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.200/bifrost-v0.0.200-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "cc5a55c13fdc2fcfa7313b30fcd144cf4b3f1df428f8cc9ef35221320834b138"
    end
  end

  def install
    # 压缩包只含一个顶层目录时，Homebrew stage 会把 cwd 切入该目录，
    # 因此用递归 glob 同时兼容“有/无顶层目录”两种布局
    bifrost = Dir.glob("**/bifrost").first
    odie "bifrost binary not found in archive" unless bifrost
    bin.install bifrost
  end

  def caveats
    <<~EOS
      Bifrost is a high-performance proxy server written in Rust.

      Start the proxy:
        bifrost start

      Start on a specific port:
        bifrost -p 9900 start

      For HTTPS interception, export and trust the CA certificate:
        bifrost ca export

      Web UI: http://127.0.0.1:<port>/_bifrost/

      Visit https://github.com/bifrost-proxy/bifrost for documentation.
    EOS
  end

  test do
    assert_match "bifrost", shell_output("#{bin}/bifrost --version")
  end
end
