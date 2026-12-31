class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.242"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.242/bifrost-v0.0.242-aarch64-apple-darwin.tar.xz"
      sha256 "32c761333d47b43f86c050c6b5637e8490e702b8237979e68bb081aff886a97e"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.242/bifrost-v0.0.242-x86_64-apple-darwin.tar.xz"
      sha256 "e2765cc60855ec722a8bf5c35fd355fef3185fd44886b8c83b0048cdb9b4059c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.242/bifrost-v0.0.242-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "8b30775244429748b5d43035b5f697b82d2450d72cec2a39122b9295d6a4bccb"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.242/bifrost-v0.0.242-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "a775a264784144ce28606d937139eb2112f65efbf8d9dc1a58e7159dc86b4344"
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
