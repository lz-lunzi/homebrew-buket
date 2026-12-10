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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.10/omp-darwin-arm64"
      sha256 "d958bb3fa8719de2a32f58a62eb5403ac5a05fd77f90eb9dc14cb6d17bfd3539"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.10/omp-darwin-x64"
      sha256 "1f290e3e1e8193a0ff2abd4f66722a8a6ed5ff11c9e8526a9b3b59680caae17e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.10/omp-linux-arm64"
      sha256 "87facb00affa126b7e357272223ad080c835178f7ecdcd5bdd992b379d115bf2"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.10/omp-linux-x64"
      sha256 "1c96e9e542a88e4aa71af4b4c2c74066956b96b348a951199bbb437f94c41c18"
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
