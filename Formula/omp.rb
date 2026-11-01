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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.15.0/omp-darwin-arm64"
      sha256 "d36dfabf0ee52d6f08efadb59c46f0349545c6f6975522417adae29646e73e34"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.15.0/omp-darwin-x64"
      sha256 "dc86c67ff66418403dcf62a62bf8129fae8f24e50a1b4099716c8d36914fe204"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.15.0/omp-linux-arm64"
      sha256 "6d7d65030ba562d73cb0687b9710e0ac597b362a185d1911e7b211706dadd4ac"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.15.0/omp-linux-x64"
      sha256 "6737ee2415555a3656cc7b89c14d1c25c18658ee4c0fd4f7309705149ccb7b0f"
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
