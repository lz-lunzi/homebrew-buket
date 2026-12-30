class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.19.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.1/multica-cli-0.19.1-darwin-arm64.tar.gz"
      sha256 "03fd928227ca46d13e6c3705e93b6a33fa0a70da0b030b635707365027c51f82"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.1/multica-cli-0.19.1-darwin-amd64.tar.gz"
      sha256 "1a747402689bd979fd15fb6d029f41d7197087e9dd00e38b38876a8d6a69711c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.1/multica-cli-0.19.1-linux-arm64.tar.gz"
      sha256 "3fffdcc78e192236aaf75c8f377b6a1ef73dceb47c94ade598ea3dc77b1d9cdc"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.1/multica-cli-0.19.1-linux-amd64.tar.gz"
      sha256 "f66812179473df44f1bddf176b017cf3c2874bd5f32cb2d10c14399b436ac225"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
