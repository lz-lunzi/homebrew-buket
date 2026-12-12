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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.1/omp-darwin-arm64"
      sha256 "1aed978fbff8fe8e735f0be59574be14ed9731037dfce09c16c9470ca974401f"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.1/omp-darwin-x64"
      sha256 "8e1867dadaf86c2249ef1cf42455726f505d9208ca051396da17418013ac4298"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.1/omp-linux-arm64"
      sha256 "0ef2dd64f3e450be8bd8afaec574779296d7c38abff2cb43c393d434d6332dda"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.5.1/omp-linux-x64"
      sha256 "c87d455208e2bb0787f5ede29384272aff0b1be833fe303cc53c0d494a893148"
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
