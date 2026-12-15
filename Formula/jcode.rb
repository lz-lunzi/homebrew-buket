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
      url "https://github.com/1jehuang/jcode/releases/download/v1.9.0/jcode-macos-aarch64.tar.gz"
      sha256 "888934cc15b9f35ee67ad4b9da615b6f06c0e69a57a4dbf6bfbe68fa920a021e"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.9.0/jcode-macos-x86_64.tar.gz"
      sha256 "f8bf44f2dc68cd97c7a21d53d31d436e4ea37100141ccc1f6423b69e72f76884"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.9.0/jcode-linux-aarch64.tar.gz"
      sha256 "bbc424fb50c8075070a2842dd165120324ca9c2de4123fa718caebeb0615343c"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.9.0/jcode-linux-x86_64.tar.gz"
      sha256 "28c8effcd3fc2847e2ccfdd7276b70bede686d1ad3767fb3934c34b728d00f9b"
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
