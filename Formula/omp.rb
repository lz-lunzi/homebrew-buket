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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.14.0/omp-darwin-arm64"
      sha256 "608843959ab34295d52460dd09dd7d548b6c903c08a83c67954c2d4c36fd1f5a"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.14.0/omp-darwin-x64"
      sha256 "fc119dff47f99569e32b0a2b10c25db9733ac6faef6ca005539b6e6f610e5984"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.14.0/omp-linux-arm64"
      sha256 "dba8d170499709bc87359e02e677821aa76a6ef998ca0254578fe4ea07aff5bc"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.14.0/omp-linux-x64"
      sha256 "e7dd2b606c4ebe9d1a7bcfad1b8820db968cd6b05409fed1c6bc8db0b6a95a8f"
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
