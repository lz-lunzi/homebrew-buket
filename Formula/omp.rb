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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.15/omp-darwin-arm64"
      sha256 "248c61b5bb3945ded2bfaff37756dbcbd454532b5ccd2150d0c9248c5fe1a19f"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.15/omp-darwin-x64"
      sha256 "29d9432bb19aabbf037247552894248057bd0da875f2a98190a38832f34b17ce"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.15/omp-linux-arm64"
      sha256 "e5138fbdd53e5c2a2111fe041ee80d3ab764aa31f79322c5c3f5caf97c2cc933"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.15/omp-linux-x64"
      sha256 "22128f20eaf1b28b6970877548485120ce33061d40ef842622f4d532785d0b4e"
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
