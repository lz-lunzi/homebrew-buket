class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.18.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.18.0/multica-cli-0.18.0-darwin-arm64.tar.gz"
      sha256 "4b9ff04755f25d71bd356b97105456e8f7b809089dfe87602c2d6d15b996ff5f"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.18.0/multica-cli-0.18.0-darwin-amd64.tar.gz"
      sha256 "934c75c0d06e79660e65365b21d880ca69b68b115b93792872577aab85b92a9c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.18.0/multica-cli-0.18.0-linux-arm64.tar.gz"
      sha256 "93c50104aa89411466b937b4a56deb514edca16513613e5992749fd3a2e40895"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.18.0/multica-cli-0.18.0-linux-amd64.tar.gz"
      sha256 "9c1bb83ba409e3fd6cb89e42ab84a7608027781226b8a40622b7d458158836a8"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
