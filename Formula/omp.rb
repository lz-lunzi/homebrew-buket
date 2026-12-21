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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.8/omp-darwin-arm64"
      sha256 "15df795bb7a5220d33936df5c3696826a134e110a580d38bce32703a4bc3d8ad"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.8/omp-darwin-x64"
      sha256 "4be907add6403ca2625d4a3e165893cdfbc7c023a3313319609a1d9e97745efb"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.8/omp-linux-arm64"
      sha256 "6aed84be2ba49110eaae078edf0b4a7be1e9a7a77a034b0824ebaabcc88e9163"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.8/omp-linux-x64"
      sha256 "a6a53f1c4f9df12cb8d0b26ab323add15ac4e8fb8e1f1f35edfeb81c00d5608b"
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
