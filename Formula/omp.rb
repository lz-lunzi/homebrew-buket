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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.3/omp-darwin-arm64"
      sha256 "87e8e593046dfb1047e359ad845648ffc8bda91aa59a9785690d5107f562c32d"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.3/omp-darwin-x64"
      sha256 "8c09dd1afafca855e817f5eb4f865a16fd31bb47a4bd205363cdf472ededb311"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.3/omp-linux-arm64"
      sha256 "c49a84875d915c7d0de8bb69fe180b3bf53c16600bc4d5a61ea22ac2b3ac45c9"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.18.3/omp-linux-x64"
      sha256 "8c9a178fed74ec1da21aafb7d28cd9839b3b0c9e7d607c86cc3b6177355729f4"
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
