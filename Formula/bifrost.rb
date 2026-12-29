class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.229"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.229/bifrost-v0.0.229-aarch64-apple-darwin.tar.xz"
      sha256 "8a44bce9a7b6aef7f38d680896096615cfccae3678400712440987d32d5c6de7"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.229/bifrost-v0.0.229-x86_64-apple-darwin.tar.xz"
      sha256 "54e718aedc6b3722dae1ea35fdb377cd9a29ab784a8d4377b440d874584e38c1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.229/bifrost-v0.0.229-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "d13585f8ab885c873d320de0e7e2c18adb36e0b7300314f8bf7926e3e00d8de7"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.229/bifrost-v0.0.229-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "fa002ef2a79a34b9fa771c8e560c85ddf1f950d854a4f632e0af1c08e6c7e979"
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
