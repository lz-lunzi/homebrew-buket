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
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.0/jcode-macos-aarch64.tar.gz"
      sha256 "0ee295170a89f360545a2f9a1739d998ee15b961e8194d2cdc9c26e25c53f72f"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.0/jcode-macos-x86_64.tar.gz"
      sha256 "8ced039416761bf68ae978d6331644d9c591cec2066b16be73e9f7119dc71723"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.0/jcode-linux-aarch64.tar.gz"
      sha256 "d0d1c5ad8aaac87e3827af256b274660895ebfa22010d01f45d39e151528bf19"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.0/jcode-linux-x86_64.tar.gz"
      sha256 "eef849b09705cf414eb81b6ebda7458caa5500c48113cda91393c6e053f4dc3c"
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
