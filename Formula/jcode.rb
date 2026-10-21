class Jcode < Formula
  desc "High performance coding agent harness written in Rust, built for heavy multi-agent dev workflows"
  homepage "https://github.com/1jehuang/jcode"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.0/jcode-macos-aarch64.tar.gz"
      sha256 "46df33fabe7d30de9fd4b44684d0d402606edec04d793d7d8391c79807acde62"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.0/jcode-macos-x86_64.tar.gz"
      sha256 "6debb6b8687f03126831331e1c0de939db7fadedda3c11d02303e84843dbe99a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.0/jcode-linux-aarch64.tar.gz"
      sha256 "11d8534227a8234963f6c0aa2ed26a6386380a0709bbd061ced6ec46fb5ec69f"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.0/jcode-linux-x86_64.tar.gz"
      sha256 "d595e38bf8629730487da7f2c3eed79b9935d442ceb6af4cc89ff49ed7013cf7"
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
