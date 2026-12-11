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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.0/omp-darwin-arm64"
      sha256 "e2db3221f66bdd5651dde165d12a9a3d966e20bf90e3dd090ed66c1ae4684023"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.0/omp-darwin-x64"
      sha256 "f874fc8320d3c27ffd5f59519b7d583ad481f305dd2d1a97c7595c90968a8a4e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.0/omp-linux-arm64"
      sha256 "133f47568ac5cdaa4490f1b4b4a62766a11f94d8674902efa518efcf77cc0345"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.0/omp-linux-x64"
      sha256 "121da09c31e57240efcad8d0de15bbd0f6274b8dc662eba7e37821d1f03424c9"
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
