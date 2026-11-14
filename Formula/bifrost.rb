class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.204"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.204/bifrost-v0.0.204-aarch64-apple-darwin.tar.xz"
      sha256 "9360328d40082d9a14a80aeeb6d0e0c8e5c2c9fcc1033255854e84b4227ea246"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.204/bifrost-v0.0.204-x86_64-apple-darwin.tar.xz"
      sha256 "d939aeb00c977be35b1442ff51207be97d7ff1af1627f56d273e963151e53d9a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.204/bifrost-v0.0.204-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "003f26e42e7e3b406c7e4ff8fc12a0e22af53ed4b82f89a284e9ec2de4741da0"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.204/bifrost-v0.0.204-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "69d2c106a4551e93d3fa4296717aed6c34a3f657e8282d30d232d462150f14ea"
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
