class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.214"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.214/bifrost-v0.0.214-aarch64-apple-darwin.tar.xz"
      sha256 "b32319ae20b3137b8e2703327d8094a386a75f57777861552a3802d5478139ab"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.214/bifrost-v0.0.214-x86_64-apple-darwin.tar.xz"
      sha256 "3299689a14850886e685cbd82f2ecc95febb381d23d5b9619596f8597810faf9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.214/bifrost-v0.0.214-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "0cee2b840ef8a275700c92222068255da8db5e8fe537545f8246d3e767ae10f4"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.214/bifrost-v0.0.214-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "441276a7260d97762c685106a07de76d71f4841a5cd25def61692ae582b951f4"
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
