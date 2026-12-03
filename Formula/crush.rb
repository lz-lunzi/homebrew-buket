class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  version "0.105.0"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v0.105.0/crush_0.105.0_Darwin_arm64.tar.gz"
      sha256 "0e904b27773deb3a5f338c6f44361d56660a086bcc72e96862abab5bce30861a"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v0.105.0/crush_0.105.0_Darwin_x86_64.tar.gz"
      sha256 "1ad76de400c7ee4946c320419af34a8fe6f21474d5005d6a763dbb1e7649fdb9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v0.105.0/crush_0.105.0_Linux_arm64.tar.gz"
      sha256 "3c722c66f374e6fe73c5ecea315eccb261e5ac1e61248fe5c8b583fb8e5292a9"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v0.105.0/crush_0.105.0_Linux_x86_64.tar.gz"
      sha256 "6ead7a88f2e947213ce80e4cbd3fe39bfabf30de28c1244d81ac05bd38f2e1ad"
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
