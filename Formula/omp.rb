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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.3/omp-darwin-arm64"
      sha256 "a2ed6dedfee33a6d35e56218eeca05f23c226658d6f6da0356ee13a56eaae7be"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.3/omp-darwin-x64"
      sha256 "de65650ec0e09dac9d0f5ec048da5a5f3e87ce9fb1f3883f50cc8ae7cb73b9d6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.3/omp-linux-arm64"
      sha256 "dde2d414abe6c126945ad2d8fe7c453563f672eeef2b6c837d8af0f8655a4a5c"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.3/omp-linux-x64"
      sha256 "ea713a087e5627cc4aecfba4385e6a47c8f428df85cf1ba61a8ec103e2f7388d"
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
