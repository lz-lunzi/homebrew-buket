class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.218"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.218/bifrost-v0.0.218-aarch64-apple-darwin.tar.xz"
      sha256 "5a338bccee2a8ae3532519363941ca5b5976a3f86d21a8d45dbd52ad74672ab1"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.218/bifrost-v0.0.218-x86_64-apple-darwin.tar.xz"
      sha256 "ea948031c958b1809eaac244b78f690bc0de66b74e815c7592f0504785315c3e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.218/bifrost-v0.0.218-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "493196bfb49554c666da8836b768a85d278545cd4e643f24d5a449fc2557c5db"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.218/bifrost-v0.0.218-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "bd1d8436278762fffab241c6dc894c173c270b52e897a492b3effe2cc3059b47"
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
