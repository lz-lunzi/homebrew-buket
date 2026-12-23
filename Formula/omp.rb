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
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.12/omp-darwin-arm64"
      sha256 "52a289612096f0f69e5cea2454a38d2b54a2950dbfa5776afc8ca36a1a8d833c"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.12/omp-darwin-x64"
      sha256 "98c07d1fe501b331352ee2a3c771bed14038f6ae0f63cbdf04143d9d20f01127"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.12/omp-linux-arm64"
      sha256 "94e73e23e5f2bf6d937ad208cbb5c377f99223c9557bfef2b5943287dde296c0"
    end
    on_intel do
      url "https://github.com/can1357/oh-my-pi/releases/download/v19.8.12/omp-linux-x64"
      sha256 "061ec1c776ecea3e24ee8b790aee7ee4e1f5280d9a0bacb73bf34ba3e3bb6892"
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
