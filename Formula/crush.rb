class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  version "1.2.1"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.2.1/crush_1.2.1_Darwin_arm64.tar.gz"
      sha256 "c2f516079e1086c529208ae54922ac4b67f4d67264a110a11ff721045c08e6cb"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.2.1/crush_1.2.1_Darwin_x86_64.tar.gz"
      sha256 "771f34c627f2503de2243a542e342e4a777073a1da9129543027b5bc138d2023"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.2.1/crush_1.2.1_Linux_arm64.tar.gz"
      sha256 "988af6b6c4919405dd599a90b8c7abe51bfc1466cb4cc2fa5589dc43d1055207"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.2.1/crush_1.2.1_Linux_x86_64.tar.gz"
      sha256 "08ce8cb885c354d0a6585b48e6cfc188229b192efe31547581cd55a3827908f3"
    end
  end

  def install
    # 压缩包只含一个顶层目录时，Homebrew stage 会把 cwd 切入该目录，
    # 因此用递归 glob 同时兼容“有/无顶层目录”两种布局
    crush = Dir.glob("**/crush").first
    odie "crush binary not found in archive" unless crush
    bin.install crush
  end

  test do
    system bin/"crush", "--version"
  end
end
