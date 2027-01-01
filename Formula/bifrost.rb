class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.244"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.244/bifrost-v0.0.244-aarch64-apple-darwin.tar.xz"
      sha256 "5ccf33392ff9c22166776cc33e474f24ff6b913c6407676c9b4fddf7a6d903ca"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.244/bifrost-v0.0.244-x86_64-apple-darwin.tar.xz"
      sha256 "ebd37527e377dca01213742970a949431fb3db292337c27f2813858709463ef7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.244/bifrost-v0.0.244-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "366008af30b0cb5bb97d7d4c149691f7661453f87d9086cf652637bd11a980d8"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.244/bifrost-v0.0.244-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "f6bcb5ff2a63bc2bb97bdb16da83d12b0cfef6516a635cc2d22056095cd260cc"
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
