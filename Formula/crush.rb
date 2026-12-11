class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  version "1.0.0"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.0.0/crush_1.0.0_Darwin_arm64.tar.gz"
      sha256 "028640796960b6c9533204d4ecf49ddda8617c81f934f71ebd66311ed0b351d7"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.0.0/crush_1.0.0_Darwin_x86_64.tar.gz"
      sha256 "9800ed96ca5bb5a09fbfa54174a3dc0a28d120bedde5c33b5f8b9bfdccb3627e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.0.0/crush_1.0.0_Linux_arm64.tar.gz"
      sha256 "5fa575b79f7546bf6a953b3077effd2026c30825ade12c0dfc67150eeff9ab3e"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.0.0/crush_1.0.0_Linux_x86_64.tar.gz"
      sha256 "0f4b5c737e080a6d85dacc7b947523198732b543c89d98b686bf7a1d5dabb99e"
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
