class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.222"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.222/bifrost-v0.0.222-aarch64-apple-darwin.tar.xz"
      sha256 "c2fb36dea4399b9811c88d4db12f266c358bbae1b6d911617a6ee835641b3ef9"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.222/bifrost-v0.0.222-x86_64-apple-darwin.tar.xz"
      sha256 "158dfcd227e59848ebd68b99c66e998fa9070dfda339a49055241700845209fc"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.222/bifrost-v0.0.222-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "f8230cd2123789ad8ab0bc83a484e8ef616fb519393fe5b8661ca81fff931040"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.222/bifrost-v0.0.222-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "e8fd07c2f4f4bd0a1582f4df9bb739f541c6a8be2e67856bcc4651c637dcef91"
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
