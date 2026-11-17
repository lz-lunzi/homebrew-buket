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
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.22.0/omp-darwin-arm64"
      sha256 "d185113d63eba23925e5d70ab661a424b827c06c98f8e766c3bf4ad62ddaff9a"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.22.0/omp-darwin-x64"
      sha256 "a1933196fe54bac3d518ccf7e5cc11849dd207b710cda431c465a12d173ff035"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.22.0/omp-linux-arm64"
      sha256 "7238dd213d5c61bc9bf51735d552bc71901fdd44329f862b0a971146b1cdac3e"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v18.22.0/omp-linux-x64"
      sha256 "f706b27ba845834d8f8360705a2e9ba1534f3593fa24411d41358272de33642b"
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
