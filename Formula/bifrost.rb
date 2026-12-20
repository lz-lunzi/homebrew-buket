class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.208"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.208/bifrost-v0.0.208-aarch64-apple-darwin.tar.xz"
      sha256 "afcaf2c9b9e0a6ceeb93dce4f383a92b23eac7979c383bd8575511a4a7ba9718"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.208/bifrost-v0.0.208-x86_64-apple-darwin.tar.xz"
      sha256 "0e67d6cea80a187b3943952cf56c13a28f13a3b40b0f32b2b413720024b75b75"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.208/bifrost-v0.0.208-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "5dc2836a6a5a2fe9cd5d39e1ad29b43360fc96182f502ae5ab0b048b6e4a2a08"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.208/bifrost-v0.0.208-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "f983a823274d88411249ebe60a288d989c3e78a65cbb415f3cd829baf5d85eca"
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
