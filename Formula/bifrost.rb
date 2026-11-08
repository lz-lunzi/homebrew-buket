class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.203"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.203/bifrost-v0.0.203-aarch64-apple-darwin.tar.xz"
      sha256 "7a85f29865a23783efc18ed5408578661e78f2e4298f7b7cb1bfa524e7346a68"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.203/bifrost-v0.0.203-x86_64-apple-darwin.tar.xz"
      sha256 "35ae7f713ae1024d48d0c1ac0b8561535d05b995d7ec2cec64e698ef7719d918"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.203/bifrost-v0.0.203-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "6e9d0f54c73c30ff98415b5600ed05e9414dfcb8fd4caee7b4ba6319b6002446"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.203/bifrost-v0.0.203-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "1b2db2b0b998871acd66d367ca57c85c0fc81be7df603908da069f43248f8a16"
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
