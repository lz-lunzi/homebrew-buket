class Jcode < Formula
  desc "High performance coding agent harness written in Rust, built for heavy multi-agent dev workflows"
  homepage "https://github.com/1jehuang/jcode"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  deprecate! date: "2026-11-06", because: "moved to homebrew/core", replacement_formula: "jcode"
  disable! date: "2027-11-06", because: "moved to homebrew/core", replacement_formula: "jcode"

  on_macos do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.1/jcode-macos-aarch64.tar.gz"
      sha256 "3623164d518b0c9d443ab07052084244b379e8a3377037db67d2382220f4ed14"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.1/jcode-macos-x86_64.tar.gz"
      sha256 "d7d53c40b1e105926e06df5aa02c0f082616d602bbd20e0c318248ce3fdad4c9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.1/jcode-linux-aarch64.tar.gz"
      sha256 "f66ffbaf7c4c0124f45d6c8616571146deb8509b8beef2e8c0d76cc35dda9b91"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v0.99.1/jcode-linux-x86_64.tar.gz"
      sha256 "0b2a612de97c6e01ae6de1c0cff555b3460cf8364d1a11d2f8649fc0c9d7a1e6"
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
