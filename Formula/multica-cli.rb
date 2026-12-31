class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.19.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.2/multica-cli-0.19.2-darwin-arm64.tar.gz"
      sha256 "a0c9b118a446f040c7c356163543b8c083d8f0e62e3396610a8653e030bfc1d1"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.2/multica-cli-0.19.2-darwin-amd64.tar.gz"
      sha256 "97eb6d2a2617d27cf6f8beac6f115dfd5f3204bf5db184354d747814f8182bd6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.2/multica-cli-0.19.2-linux-arm64.tar.gz"
      sha256 "ae79882bf0adc92c8e4428b9ad8ffce87b85df575bac1c70b881f4fce4ece9dc"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.2/multica-cli-0.19.2-linux-amd64.tar.gz"
      sha256 "c418962611870d288a664713f05532398fe0e38962dd48ab47e6b4517d975c98"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
