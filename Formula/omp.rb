class Omp < Formula
  desc "AI coding agent for the terminal"
  homepage "https://omp.sh"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.2/omp-darwin-arm64"
      sha256 "59b9fa34f8226dadb83f6989748abc6f0e63dd96e2fced63c958f6a0270ccc65"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.2/omp-darwin-x64"
      sha256 "35f19c470cbba7cab735f53fd94574562abf5e68f8a47d27daaff2748689941f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.2/omp-linux-arm64"
      sha256 "c1b18d0796227ab69604b309fdb71d92c90fcafb634215636ea34057e82b5996"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.2/omp-linux-x64"
      sha256 "736190070275a4980d27e595ff63cb6a395e4ee938f8d2ab64dff0950708801f"
    end
  end

  def install
    bin.install Dir.glob("omp-*").first => "omp"
  end

  def caveats
    <<~EOS
      Omp — AI coding agent for the terminal.

      Get started:
        omp --help

      Configure your provider:
        omp /login

      Visit https://omp.sh for documentation.
    EOS
  end

  test do
    assert_match "omp", shell_output("#{bin}/omp --version")
  end
end
