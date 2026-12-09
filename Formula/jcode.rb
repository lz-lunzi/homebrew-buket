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
      url "https://github.com/1jehuang/jcode/releases/download/v1.5.0/jcode-macos-aarch64.tar.gz"
      sha256 "678d6e3a8de6c94cbf5cd455520918f6d176c45212ee540e52bb1d5cf1117d9c"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.5.0/jcode-macos-x86_64.tar.gz"
      sha256 "8c95d6610b92cce1c31dbfd0747ae0c4d1c7da8377f28e1cc1bcbacd4d7a1f81"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.5.0/jcode-linux-aarch64.tar.gz"
      sha256 "1a67023f038bde3f537a39bb96bf150e4640487a9efc3d3b8d7f9b059df169a2"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.5.0/jcode-linux-x86_64.tar.gz"
      sha256 "bc24783f9dcb7a49453ce8b975b97855bf3e3892a7c4a8c2013a1ff156cd0087"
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
