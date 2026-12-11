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
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.0/jcode-macos-aarch64.tar.gz"
      sha256 "073312349a65531bdcd4cab70a26173d8230270b670afffed90900f204462919"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.0/jcode-macos-x86_64.tar.gz"
      sha256 "0a6bdbe91503720dbf74b08633c9d71642c151a6acd5024c6cf1c5038e47286f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.0/jcode-linux-aarch64.tar.gz"
      sha256 "d46c0257cf7fcdc14e8ecfe5c7df22b7feddc1e04ceed4dfa8bc3820d5341ecd"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.6.0/jcode-linux-x86_64.tar.gz"
      sha256 "88a47e6067ff0e6721d6e101720050eb9183b48da3475d832bbc811495e88ce4"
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
