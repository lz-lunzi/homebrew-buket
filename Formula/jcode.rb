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
      url "https://github.com/1jehuang/jcode/releases/download/v1.4.0/jcode-macos-aarch64.tar.gz"
      sha256 "72a78c88ec6607977ea5fd4dc51788374bcfb22e60c923d565168fa45dcd91ab"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.4.0/jcode-macos-x86_64.tar.gz"
      sha256 "5467d84e01a3d21c9fba735625d3af0e860ed3c9d034e272a0f3df97d3520a45"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.4.0/jcode-linux-aarch64.tar.gz"
      sha256 "6bbbca23f3dfcb9a114a1afd3ab44f70b47dfe69aa4445ae6569baaac303fd97"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.4.0/jcode-linux-x86_64.tar.gz"
      sha256 "59d8ab3ecdf70b8153f6fb6672fb0fcf1c5839d21fb0ff385a020e8d7f73a247"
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
