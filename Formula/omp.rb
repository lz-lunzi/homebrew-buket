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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.20.2/omp-darwin-arm64"
      sha256 "e2de0974ce581bfcf2044ea795c712fa240fdf8304f7bdb4b3d81b154d2b57fc"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.20.2/omp-darwin-x64"
      sha256 "4896674a500de3e0aed700077c67739ce6aea5ecd61d100fff174143daca693b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.20.2/omp-linux-arm64"
      sha256 "7f809e51638c2ace701244923d5ec62485bbafd74db75da742ace30c87a91ebf"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.20.2/omp-linux-x64"
      sha256 "f34cfa57311ed67a45f01bb1a21519cad4d74875d181316f00fa0cd6a4abcaaa"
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
