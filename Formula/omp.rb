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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.4/omp-darwin-arm64"
      sha256 "6a1e00c7cfc55019e4dd064ce34e13743f3425d16dba672d035441e683571e5b"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.4/omp-darwin-x64"
      sha256 "97117f07850757b26690e6dfe726a74a89eae9dfeae787fe085d12764609d1e3"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.4/omp-linux-arm64"
      sha256 "b203832b7a232d50148c4e7b070fb897a09156f1bc9a13111525491c90c59ef6"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.4.4/omp-linux-x64"
      sha256 "4dd0a99606debdb0cc3bf374583ef687216cf977837d06c6d3cc998ce550f9f6"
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
