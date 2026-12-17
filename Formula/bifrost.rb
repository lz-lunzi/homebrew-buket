class Bifrost < Formula
  desc "High-performance HTTP/HTTPS/SOCKS5 proxy server written in Rust"
  homepage "https://github.com/bifrost-proxy/bifrost"
  version "0.0.207"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.207/bifrost-v0.0.207-aarch64-apple-darwin.tar.xz"
      sha256 "d9b940893f23ea67d46f2d6cb6fe0d7205ba33b24f839bc8da33c331b67b3bdd"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.207/bifrost-v0.0.207-x86_64-apple-darwin.tar.xz"
      sha256 "e57784936870515fc52038469065da7211ea93d02cb7b9fc99a60c56e5a06776"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.207/bifrost-v0.0.207-aarch64-unknown-linux-gnu.tar.xz"
      sha256 "db7ff2d9ea567cd67719b8c7d6cfca0d3d01fa27961e6560620ec956a99c8740"
    end
    on_intel do
      url "https://github.com/bifrost-proxy/bifrost/releases/download/v0.0.207/bifrost-v0.0.207-x86_64-unknown-linux-gnu.tar.xz"
      sha256 "9f470144142fb8674618449c361d8b5c46c6da248196c8afff85353f19c47aa4"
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
