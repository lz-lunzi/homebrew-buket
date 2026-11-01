class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.202"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.202/bifrost-v0.0.202-aarch64-apple-darwin.tar.xz"
      sha256 "d552bf467f69a8e9061354b22f25245a8d7415a405663ac3f60354ebfa9cc0a2"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.202/bifrost-v0.0.202-x86_64-apple-darwin.tar.xz"
      sha256 "f14e87c06dd24deb25ad61d20b99f853b7cff92595f2777b5601420297c61549"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.202/bifrost-v0.0.202-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "9c29d68f023d48c6e695cb08b252a5fe3550fb7447de03dc5d8b72ab9b02be65"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.202/bifrost-v0.0.202-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "456955a60629b5d0a8610584f00456969d9820e24c4901214a0c33778b4f1271"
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
