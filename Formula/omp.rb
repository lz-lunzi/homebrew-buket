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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.2/omp-darwin-arm64"
      sha256 "5cc012eaac4ad9e59cb8f766e6f3f266a0245634cec15837b98eb29c9b3a26e2"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.2/omp-darwin-x64"
      sha256 "9728da1268c7cb628b818e5bbea4535c5599d6227d75e935fbeb2a23de5a8ee7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.2/omp-linux-arm64"
      sha256 "976012b4aaf61b0fca517e7f0f03228f054926126f3385c7a9a7658462c61329"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.2/omp-linux-x64"
      sha256 "5ec0df3955968ae00b4602b953163545631dfeb3bc753e258da0a5f5fe80cd30"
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
