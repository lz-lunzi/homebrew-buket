class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.201"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.201/bifrost-v0.0.201-aarch64-apple-darwin.tar.xz"
      sha256 "61787f79f8fee33dd63cb04b2c93263f4ea812d6d677d1e44786f0f605026f7b"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.201/bifrost-v0.0.201-x86_64-apple-darwin.tar.xz"
      sha256 "2465009a46feee1b20b158ebfa5c1784d9cd49eb920f33241ee04f8e95656f3b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.201/bifrost-v0.0.201-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "a783e731b488f96706cc2d3400623a522d477d2aa0458a8c51babce51d8eabbb"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.201/bifrost-v0.0.201-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "219bf26877fcc6ba45f40954e250ccd6f83ae34b9857a5ae855addca6a102f96"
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
