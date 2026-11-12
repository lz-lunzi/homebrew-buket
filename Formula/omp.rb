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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.19.0/omp-darwin-arm64"
      sha256 "d469628ae8b847617087cc987a628868e4cac53deb5f99451c8cfc4eec5e7e8d"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.19.0/omp-darwin-x64"
      sha256 "bc2a090133225284e7b8026a75e571fab4ab691532af0540ed2bdc6d1ce8d9aa"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.19.0/omp-linux-arm64"
      sha256 "61826bf89c2c0512417fee05fa2f486e60ee11b23ea95a17257a6c49edb6b8d5"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.19.0/omp-linux-x64"
      sha256 "b44fda2ae5c9cce2bbe124d1672cba532a136d9e1eef68599b16efcd3bc5c626"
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
