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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.1/omp-darwin-arm64"
      sha256 "c8539978d3e7d82889252b170f1605b2ad1003315690a8c3568d1337958a1413"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.1/omp-darwin-x64"
      sha256 "b65c683a646088b3697905fd65ebc0175b4ec662b6e35b88518a45bfe2177e92"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.1/omp-linux-arm64"
      sha256 "6bedfa2586156e7afdea5885c994b4f46e9b60369cb044c67d7bdca8e36af320"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.1/omp-linux-x64"
      sha256 "475506912c5973958ceafb8ccfb1a52ef0208a46eb37daf74b726d7faad0a9cc"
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
