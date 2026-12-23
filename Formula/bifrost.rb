class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.212"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.212/bifrost-v0.0.212-aarch64-apple-darwin.tar.xz"
      sha256 "5e242ca115e75598d86222afb11ef2428c9ff86ace8712c670e90127f3a79e31"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.212/bifrost-v0.0.212-x86_64-apple-darwin.tar.xz"
      sha256 "7c1d7f8ee06949b6b99c195b9203982731c104cf8d791254f382b4c32ab9b1dd"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.212/bifrost-v0.0.212-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "a0a36cb5df331e93fbb5d0352d40594f06326d30fb359af5b48c378c35168f9c"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.212/bifrost-v0.0.212-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "1268b7d7656b385f04629bbb964b4a8f0fd9884fd9b020fadcac328408912320"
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
