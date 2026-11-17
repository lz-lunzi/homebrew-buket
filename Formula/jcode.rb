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
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.0/jcode-macos-aarch64.tar.gz"
      sha256 "1ac9a567ee76cc21efacae88ffd77eb3cac7e7d162b1d288d1b93ede3a767a76"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.0/jcode-macos-x86_64.tar.gz"
      sha256 "cf83af4f82eb524a46e3d7979f5fe0277c52571b5e30f04c2f5118147cbdf49b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.0/jcode-linux-aarch64.tar.gz"
      sha256 "4fcdc8db49939ab59c8b0373e099eb1f2554a755301ab33e0d97baca22a342e4"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.0/jcode-linux-x86_64.tar.gz"
      sha256 "88e5a25ddb955afc89afd6122950f12085f792549556ff20710385790e5ef29d"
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
