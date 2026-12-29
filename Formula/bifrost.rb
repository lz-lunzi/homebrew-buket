class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.233"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.233/bifrost-v0.0.233-aarch64-apple-darwin.tar.xz"
      sha256 "35180051e98412d450aa29cd2f7eaec1211b1c4526973325ca50d19713201a0c"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.233/bifrost-v0.0.233-x86_64-apple-darwin.tar.xz"
      sha256 "306ef29e49a8dfe2958bdc795b1de71bf51de9e9417796272c4478402ed228ca"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.233/bifrost-v0.0.233-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "d2079c6f1138e324194d9b79bfe02b8ac401cd7c858dc224fe9aeaf330b7413a"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.233/bifrost-v0.0.233-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "e01cc5e2b03c5084fe28487f4151219419d7c5f0465742ad243f4b524492b0e3"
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
