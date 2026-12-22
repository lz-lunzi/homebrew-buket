class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.210"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.210/bifrost-v0.0.210-aarch64-apple-darwin.tar.xz"
      sha256 "8d34bac5e95b181369c7bc3cf9ad02a666c0fc0647f6ecbd21cab4ac7b1afad6"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.210/bifrost-v0.0.210-x86_64-apple-darwin.tar.xz"
      sha256 "163adc8098830350d5be7494cc161de5be6151092e050bbc724a547a09d54645"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.210/bifrost-v0.0.210-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "23a3a02c833b3c659d46f315ba6d2146767edfba617a6915966de9fe1091f093"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.210/bifrost-v0.0.210-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "a1148b894bf51e4a0e81e63aa9af33e76019673605b54519ec22723cd39f65fe"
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
