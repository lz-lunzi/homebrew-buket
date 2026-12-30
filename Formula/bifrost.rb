class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.237"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.237/bifrost-v0.0.237-aarch64-apple-darwin.tar.xz"
      sha256 "5978bdb0bc1a580c45f7b43c3bfbddb0c7e2688e8bb3b2023329958459808ec5"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.237/bifrost-v0.0.237-x86_64-apple-darwin.tar.xz"
      sha256 "7a25704b730490be898dc1a52f33ebed5f4d608c9d86d7fc07a566dbafa18d10"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.237/bifrost-v0.0.237-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "e0ed66dd9ca5a0df3b3241a391b7b8dffb59f5a8e06fec2274cfd1c67db42670"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.237/bifrost-v0.0.237-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "ac66a7932c26376bd075fc806ceb56ce93ef0bda58f3d0acea4eabf61570da27"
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
