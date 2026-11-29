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
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.1/jcode-macos-aarch64.tar.gz"
      sha256 "7b11788a52b534183bf70949dbab686c47def7e1df20e912176227f3049af7fa"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.1/jcode-macos-x86_64.tar.gz"
      sha256 "f75293308aec0cddf4e729e7265904cbd9952713dc7745a051b13cf74745e0a8"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/1jehuang/jcode/releases/download/v1.0.1/jcode-linux-aarch64.tar.gz"
      sha256 "483232d1242a5da8f168cb4f0128c66b03751ed0d14b581b3b430c0583932f51"
    end
    on_intel do
      url "https://github.com/1jehuang/jcode/releases/download/v1.1.7/jcode-linux-x86_64.tar.gz"
      sha256 "a323ef6064a1197c2e677a62f6313214984a036e687af11d1ac0478b23e5b89a"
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
