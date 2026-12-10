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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.11/omp-darwin-arm64"
      sha256 "b2cb2aed409ab30401184704272f90d4d924cc0b0f8f51867a182d90df60c5a5"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.11/omp-darwin-x64"
      sha256 "dcc0dad42eb01df9704f6ba697c2cc56d15b1e439d492ff77d3df7eaa3aae07d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.11/omp-linux-arm64"
      sha256 "ec7a53418562a4975026276d9c6750a81cf1cc2570071a5def56a0110afe6566"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.11/omp-linux-x64"
      sha256 "677e13a5741fbb7b5485799f90e2c5493d3aec9cc22ccb98bd8fe81cdac344e7"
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
