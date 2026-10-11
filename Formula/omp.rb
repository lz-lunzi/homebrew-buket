class Omp < Formula
  desc "AI coding agent for the terminal"
  homepage "https://omp.sh"
  license "MIT"
  version "18.9.2"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.9.2/omp-darwin-arm64"
      sha256 "f0426c1c71f10aa94d9ac5e5b74e384b1286b2947d3325be8e19fdb0f0e04088"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.9.2/omp-darwin-x64"
      sha256 "d8e224bd6cab142b4ee8136975493fdca80d5641a48b30b5efbcf090e3104ab9"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.9.2/omp-linux-arm64"
      sha256 "5dcd64f584cfebae84315d9e6122997f794b0870d336860b6d99b271ac68ff9f"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.9.2/omp-linux-x64"
      sha256 "647237242329897c3a7c0f3591fdd9cafe4a4e13872baa9bbdfe45b84f9d8992"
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
