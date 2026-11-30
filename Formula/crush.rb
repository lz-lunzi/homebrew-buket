class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  version "0.104.0"
  license "MIT"

  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+)$/i)
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v0.104.0/crush_0.104.0_Darwin_arm64.tar.gz"
      sha256 "3cd1ce44e26755159c5873bcc684b5011c55c55fc1e14dece6a752d0265a9b24"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v0.104.0/crush_0.104.0_Darwin_x86_64.tar.gz"
      sha256 "a4f7f3897ceb505c464d9526a38b52b4c30abd0973843479d261d72c525e17d9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/charmbracelet/crush/releases/download/v0.104.0/crush_0.104.0_Linux_arm64.tar.gz"
      sha256 "f89ae37cb2dd525692c324f8c6010ff19e1fd11eddf9a0228677e0270b5cdbc0"
    end
    on_intel do
      url "https://github.com/charmbracelet/crush/releases/download/v0.104.0/crush_0.104.0_Linux_x86_64.tar.gz"
      sha256 "e18659eaa503183c8e9bb30931c493d0384dd28a0b18c644e38313507bc2a405"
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
