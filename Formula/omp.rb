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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.4/omp-darwin-arm64"
      sha256 "cf46730001de879bbceafdfbd7f1d915bf09ba3be5df55bb8c8eee8b42687bc8"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.4/omp-darwin-x64"
      sha256 "021753ec6ba30583866f1c2026594f0779ca9ddc99cf3a88a705e545fd299014"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.4/omp-linux-arm64"
      sha256 "11d822b7dbb90ccd947cd400f9349cbd6bddf622cf1f8f0471cbc07e9744306e"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.4/omp-linux-x64"
      sha256 "b98d5e0703efd79d47f9fd6ee1249177a2461470297d1c7826a8dbbc0e24161a"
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
