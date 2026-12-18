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
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.1/jcode-macos-aarch64.tar.gz"
      sha256 "9019d8e40a7bcc60592bf56d7e1e644d9fedcb2a2b5024562fecac548b686544"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.1/jcode-macos-x86_64.tar.gz"
      sha256 "629243fcfc960009810391b873244b63942cf155b03086c1f8b262cb3fdfdfe0"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.1/jcode-linux-aarch64.tar.gz"
      sha256 "ac1a783d2ce4a15f5de93f798b98dec05c2aa90adf303d447da97c2f8523d6bb"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.10.1/jcode-linux-x86_64.tar.gz"
      sha256 "b6dc382e61ef32dfae87af59ee445f64bd168d4577714ea3927c758f35a3d0d5"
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
