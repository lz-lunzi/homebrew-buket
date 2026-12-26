class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.219"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.219/bifrost-v0.0.219-aarch64-apple-darwin.tar.xz"
      sha256 "db90857f2d2c557d0b0abf6fc3e91bb316e8372c7f06c05001fb9056f28ebb99"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.219/bifrost-v0.0.219-x86_64-apple-darwin.tar.xz"
      sha256 "b06b60beaa2a45fd41ba99e99aa06027acd87c10add14ec11126f2c4de87c47e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.219/bifrost-v0.0.219-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "a058f283b461f5e8b5dfead799adfcab86fb1852f4c1e6e064ddda367fda806f"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.219/bifrost-v0.0.219-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "2d41a4c9f413802d4e6dd2a8ce68e01e39cff35144d400740d9c25c52d41b937"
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
