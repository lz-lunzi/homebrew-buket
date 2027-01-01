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
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.2/jcode-macos-aarch64.tar.gz"
      sha256 "edd08d100b4e64c659a630a8ea3251e71ad2021ee462c1713b3c6f2457b4750f"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.2/jcode-macos-x86_64.tar.gz"
      sha256 "d12e7058cf7731ffc2053aae6caeab9bdf5d4c55d13e076df1be9e5ae018ae65"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.2/jcode-linux-aarch64.tar.gz"
      sha256 "5d235bba65264579f649859f9108bc6c93645646eda73268031e9dd6102a8808"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.12.2/jcode-linux-x86_64.tar.gz"
      sha256 "77e85c3422b09e09d6c88bc605beb75ce8b18099c79506f8903178bed482e6ab"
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
