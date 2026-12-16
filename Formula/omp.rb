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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.0/omp-darwin-arm64"
      sha256 "f392147ef836de1982375d83b3449bf394fcadef0f5b849c008e660e17aea6ab"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.0/omp-darwin-x64"
      sha256 "991ef3092f50100ccf9d70f42f01a52cd5f5b6f33e0cb5caf0b3a5451dabbe2a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.0/omp-linux-arm64"
      sha256 "00f305e4c1f233ff96893ed0c2483a00caa2b73277da087e3d6284c4c9372435"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.7.0/omp-linux-x64"
      sha256 "105989583211dddb13a9c56c0e671f380e33f15ab7f7e4a04250e7eaa441a216"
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
