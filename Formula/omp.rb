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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.10/omp-darwin-arm64"
      sha256 "d1f9d5c92ebd94067384b6504381597d59c90dbea46553f9a3b061969f039918"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.10/omp-darwin-x64"
      sha256 "2f7bd49f11e03193e14724730bc44c9238947d7f7570738c6245059ff1fa534d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.10/omp-linux-arm64"
      sha256 "d96c86fbcbaf46b0b226b9977aa88bf27e85e63614d0a2b7ef08cb07d30a587b"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.10/omp-linux-x64"
      sha256 "844408ef5a4cc0c269b20430fd7531d855abd38bc530f31181895330233fbdec"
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
