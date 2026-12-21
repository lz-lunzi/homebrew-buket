class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.209"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.209/bifrost-v0.0.209-aarch64-apple-darwin.tar.xz"
      sha256 "2cebd86d9f01f9b9ea08d32b0b16d12ba227a301b8997807e4550d1bd14d129d"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.209/bifrost-v0.0.209-x86_64-apple-darwin.tar.xz"
      sha256 "6428e6b84a57a227d2b2b5823c098dc5f842b1a602d93e78eba72fbb0b102fc4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.209/bifrost-v0.0.209-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "8b09d6c16ea0b4d71b4471edf176b5b889a11b1aa8bcd5cb7d46602870d130a2"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.209/bifrost-v0.0.209-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "3a4df2058c9f1733ac52b944bbcf1f406787b2c1dca742b91530c7d93b6c464d"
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
