class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.17.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.0/multica-cli-0.17.0-darwin-arm64.tar.gz"
      sha256 "c3d8029d5b4fb1030069f1cecfa5ab4035914cf88613d29b3852339588e98e13"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.0/multica-cli-0.17.0-darwin-amd64.tar.gz"
      sha256 "4f97d5b59bf1ce7f1247ab3c066f0f332aa2ef042ac76ca2184ad16cdcbb2c66"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.0/multica-cli-0.17.0-linux-arm64.tar.gz"
      sha256 "4d725cbe3190078d68b6663f8a19d94764160f9de3e813325dcae7892c40995e"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.0/multica-cli-0.17.0-linux-amd64.tar.gz"
      sha256 "61470dd5df47cfdf4aba74ecddbb721c43868f0a24d57542fe4fd8c488ddefe8"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
