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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.5/omp-darwin-arm64"
      sha256 "4b3d1e655a218a5463fcb8f3edefb4a68b3373caac4882bae3798fce4503ac6d"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.5/omp-darwin-x64"
      sha256 "b5d969d704fcb4864db8847020110031bd07c1989452a7d9f99b7ffdbe6549c1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.5/omp-linux-arm64"
      sha256 "36a160d63a9409cc2d255355d66e120918f33db7246183e7d302312260db85dd"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.5/omp-linux-x64"
      sha256 "2c43c6c31b363462bd03127f29a9ae6a855d9ebb678680f076b34dfd253bb7f0"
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
