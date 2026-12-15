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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.1/omp-darwin-arm64"
      sha256 "3c29857a594fd5ebbc56520ca95e6d3ee6f2265733b3d557706e7f19e047a190"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.1/omp-darwin-x64"
      sha256 "208a6abe1962e86157afaf136c40056ae4053bbe8b7231c316eee1552c3c6f3e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.1/omp-linux-arm64"
      sha256 "c0c5c4c24bbfb9134e600f4514e52ed91bd5e86d2f45cb225aeac5272dc544a7"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.6.1/omp-linux-x64"
      sha256 "ce184ced5af38482d20be7ae5dabe8080ef175e30c1befe7cd6667887bd255a3"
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
