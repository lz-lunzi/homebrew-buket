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
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.1/jcode-macos-aarch64.tar.gz"
      sha256 "61db7eda4166081fc9c27d9999aeb504d0f53b74bc1374cfaa5b744b90893909"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.1/jcode-macos-x86_64.tar.gz"
      sha256 "38758215c74fd5d6cc157a484ccc6cc984246a2c2317d18e3860daa0e29a8bef"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.1/jcode-linux-aarch64.tar.gz"
      sha256 "f27eddfb9a97cdb38319a750fc5dd640b67017841fa4c552b229f1b5ba406ead"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.1/jcode-linux-x86_64.tar.gz"
      sha256 "e4a0c9e576d3b6add19147396a0d39c4f6657fa0e2929a45ec0c6643ed41c5f8"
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
