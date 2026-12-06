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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.7/omp-darwin-arm64"
      sha256 "66e1c2ce221826f0b684eb4e4e1c412eac119de7da5b6541c296450d63b18fa9"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.7/omp-darwin-x64"
      sha256 "ee18f7a2b37424d59efc1092eed14e2fdefe03197cb20df277ea0082f3c4684c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.7/omp-linux-arm64"
      sha256 "494bce0722a53ebf7e48e16c6adc0c86740b598cafb3a7e90fd1898e4b11af14"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.7/omp-linux-x64"
      sha256 "74587bb885e02a175dd1b1764673ec3b7b4ae3eaefd157fdfb1caed672d57276"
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
