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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-darwin-arm64"
      sha256 "a4653c878286426d75613f17f7892c5012c99b59ff10eed4fb3712443b6a0a7f"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-darwin-x64"
      sha256 "bf664885052c0990e4ef745e8f2a754915c9f39a47ed46c7bff77cbc8f2b50b3"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-linux-arm64"
      sha256 "6ad67c90cc729bf432d5d9242c2d217c026f56b1929c85dedddc5e66221ebb86"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-linux-x64"
      sha256 "5a6c34dd6c44b823592db6e1d01814e6faa1350ca3789dbe800abf4ff6ea6e46"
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
