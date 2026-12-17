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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.1/omp-darwin-arm64"
      sha256 "76f34ddc48efe4e11a209a64fab5ee81e74e7307fe3391da0694637fa9d7d507"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.1/omp-darwin-x64"
      sha256 "4c4dc1eeacd2513633b47d16b3e56f35b03f645bfc3f0f20cbaf40d1c8015714"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.1/omp-linux-arm64"
      sha256 "b0a48fe3b18b61249f063d5a53c2fd82c148028a2fd681250c9cef7efaacb942"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.1/omp-linux-x64"
      sha256 "1089af270361ddbd299e1a0720dc5c428cf237529cc991af968eb3c83f930f1d"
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
