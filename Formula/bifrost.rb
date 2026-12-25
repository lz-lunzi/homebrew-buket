class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.216"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.216/bifrost-v0.0.216-aarch64-apple-darwin.tar.xz"
      sha256 "28824e572e914b2511b39e030dccc420094f46bf53038da3fe81ef2c74754c13"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.216/bifrost-v0.0.216-x86_64-apple-darwin.tar.xz"
      sha256 "e82dda9c2a28d2b07b544b35921c60696ff07e458c4cf85466d0ac4191c0bf28"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.216/bifrost-v0.0.216-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "5f2672610f8a846af13f5cba1809b93bd08c4f90f939da4e9671434ba679e8da"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.216/bifrost-v0.0.216-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "728e4511f7f85f40855af6af01654cdcb2ab248e794358b9b8b05c824cf3c00d"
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
