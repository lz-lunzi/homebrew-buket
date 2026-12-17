class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  version "1.1.0"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.1.0/crush_1.1.0_Darwin_arm64.tar.gz"
      sha256 "c6947caee78c21f19a0d2ab650544a8cdc4423363c5c1b32404af8fd260ef485"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.1.0/crush_1.1.0_Darwin_x86_64.tar.gz"
      sha256 "3ffb223f6e2d58550cefb85d835b2eb7f949a43b4087a2c17c4ecf3a9119c7e9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v1.1.0/crush_1.1.0_Linux_arm64.tar.gz"
      sha256 "91c386a23ee64420ec772f23f0db3b22c6964a3186595b1afdac2703500639d2"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v1.1.0/crush_1.1.0_Linux_x86_64.tar.gz"
      sha256 "240c0f0635f2817432b57e9decdbb3b55e14fd0716ae51c25b7165993a4233b9"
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
