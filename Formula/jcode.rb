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
      url "https://github.com/1jehuang/jcode/releases/download/v1.7.0/jcode-macos-aarch64.tar.gz"
      sha256 "86126a183a9aefb48790ac58fc77b6a6f870abcabd8b86c804e90fade74f50b6"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.7.0/jcode-macos-x86_64.tar.gz"
      sha256 "10e346db74f4497d9383139a4a95509b340a00eeefc3d524e93521419694c0f8"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.7.0/jcode-linux-aarch64.tar.gz"
      sha256 "9ce4c61c18e565fe7908e35f38fbb24fa6094c95ae9400f54d90cd57cac80ed5"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.7.0/jcode-linux-x86_64.tar.gz"
      sha256 "505c9ce0ab90700b4d875efb1353cd144285e24bbb3b18c31c34ab3e128440f6"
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
