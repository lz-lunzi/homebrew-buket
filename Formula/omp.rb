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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.2/omp-darwin-arm64"
      sha256 "61591508ef698dbf9c6c1a88873187a98c7ad61d0874bab2812cdb2e7ca4e943"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.2/omp-darwin-x64"
      sha256 "6722849b9e02bb5928228b3370ef34bcddd448fa9818b804b3ccb0ad5b58d23a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.2/omp-linux-arm64"
      sha256 "72fb23721a093fe9c80c99f75348f9e1360866f940bc12b8286a6671dfdd1422"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.2/omp-linux-x64"
      sha256 "785fbbe9463831d1e5848def84c1f14d5170698347b7f0bb68900c063fcb3c19"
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
