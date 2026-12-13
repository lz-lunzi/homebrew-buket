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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.0/omp-darwin-arm64"
      sha256 "7766357b8afc38f3954371b4f873aad4cab09b85c441713bada035c3ad37e453"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.0/omp-darwin-x64"
      sha256 "02651abca8ca3d324f486889948958743f288903e3b4583b2097c65764d6d5d8"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.0/omp-linux-arm64"
      sha256 "dbb26b44da4a7ac87ce24fd83df46da4b735a43a9c873782c2fda9b29fb33172"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.0/omp-linux-x64"
      sha256 "7e2a5ce837f9924b7f7f3fbd5f74577fdccf08f97e42876d4481472e27c26d7c"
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
