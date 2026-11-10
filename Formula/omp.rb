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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.7/omp-darwin-arm64"
      sha256 "0cecaac781d3c37f32ff7ecf3b6ba94842e7f058358e4748d5071d772f0aa4df"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.7/omp-darwin-x64"
      sha256 "c456307d8fb6f2e31fd29f242da678b83bf5258a73ce42c06e951c68dbb99998"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.7/omp-linux-arm64"
      sha256 "297dbd6dafb2f21277891b75471dc6c16e44ead0d39cfa7f0cd9dc3447c8a79e"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.7/omp-linux-x64"
      sha256 "ea6c216feb260a3766a591760aad06bdc608efd5c632912603f5ccb41b0a4bb1"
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
