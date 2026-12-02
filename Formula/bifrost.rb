class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.205"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.205/bifrost-v0.0.205-aarch64-apple-darwin.tar.xz"
      sha256 "ac8e204013d19bb216fae5f825798f3fd8b75e62fda480712837a340528c5017"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.205/bifrost-v0.0.205-x86_64-apple-darwin.tar.xz"
      sha256 "779a4c31de2de0b3c7b65b28d6f135dcc9c4ced9b9655fe4b76edc0644a511ef"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.205/bifrost-v0.0.205-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "652d51ce0d3d3420e246df46864375b55ed5500c70a84907d39d8678ffa3b530"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.205/bifrost-v0.0.205-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "c185095283236f829b83fdaa3a67c443a7a7f96e925c8fb0614422cfc45a0227"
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
