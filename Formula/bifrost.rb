class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.206"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.206/bifrost-v0.0.206-aarch64-apple-darwin.tar.xz"
      sha256 "ddd518bd27b5a6cda59d5044080d72ecdd94235382a5c4fa2e2593838dd087b9"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.206/bifrost-v0.0.206-x86_64-apple-darwin.tar.xz"
      sha256 "57edc45ea2588e889c476100d143a552ea3f6b6fd5f943b6f2ba893cee19d15a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.206/bifrost-v0.0.206-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "c541910dfce55118fe28689cd9f68bc173d26791a99c82d4086518235033415d"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.206/bifrost-v0.0.206-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "12ecca7fe8f7d9d0f08d9ff6e1e5e42b2b5a7dbf093f98a7fa9cec778891e3dc"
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
