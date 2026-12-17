class Jcode < Formula
  desc "High performance coding agent harness for heavy multi-agent dev workflows"
  homepage "https://github.com/1jehuang/jcode"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.0/jcode-macos-aarch64.tar.gz"
      sha256 "fda064b1bb6222e5bf073b025392caccae7775961831e779bdeeb0a2c99a7f4d"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.0/jcode-macos-x86_64.tar.gz"
      sha256 "eb094a88ce394f47fb1168c49628aa11af82c75b61486c158dfc7c6933317507"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.0/jcode-linux-aarch64.tar.gz"
      sha256 "e6160ac8587bc6ac403eb5e1a07841a887c52131c6603b8096f94449a8c37162"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.0/jcode-linux-x86_64.tar.gz"
      sha256 "9abd8f9fdbfe6c62cf38bbfb913f6505d486bbfd673889c568bf258fdf12f7fc"
    end
  end

  def install
    # 压缩包内是裸二进制（文件名带平台后缀），重命名安装为 jcode
    bin.install Dir["jcode-*"].first => "jcode"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/jcode --version")
  end
end
