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
      url "https://github.com/1jehuang/jcode/releases/download/v1.11.7/jcode-macos-aarch64.tar.gz"
      sha256 "1e22ff92826da8984265ff16d21d7a068be12f999f6e30d1ff968f2c2ec5d6b8"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.11.7/jcode-macos-x86_64.tar.gz"
      sha256 "8de9809338f791dedfc73f5ee86f9a558bba59bfe8dc2f722917e63cc190a790"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.11.7/jcode-linux-aarch64.tar.gz"
      sha256 "9345b28ede59b6154555aef2675e0eeb6ec3a06499d490b71db3fe79c5c7b03e"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.11.7/jcode-linux-x86_64.tar.gz"
      sha256 "b8188deb7f65b1297570bfff213e8e891538895ecf7719018e89810132c7372f"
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
