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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.11.1/omp-darwin-arm64"
      sha256 "bdeb1626b99dc29d844146ea7940d367e61b1032b77e1c77880125f379ca2dda"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.11.1/omp-darwin-x64"
      sha256 "4ecd91b60a87b7025b691d87b2c1f02cc170b05f02d2473806491b1d7c4f0748"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.11.1/omp-linux-arm64"
      sha256 "b6e8e13a54d5fa3b374033b35778d9e0d98bb350ad80d03c183983520e9f2db1"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.11.1/omp-linux-x64"
      sha256 "bf1e86a935b1ea26166a5280001eccea1205e6c21efe1b5853f0fd368c754974"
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
