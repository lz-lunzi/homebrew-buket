class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.13.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-cli-0.13.0-darwin-arm64.tar.gz"
      sha256 "58947b6481c1934a539959db1cb18286159ed74cc217864d7548bb88fb27ccf3"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-cli-0.13.0-darwin-amd64.tar.gz"
      sha256 "91e0968751f2b37062f5bef625d73c28755ab78809a05bc93ab8444c3899a627"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-cli-0.13.0-linux-arm64.tar.gz"
      sha256 "1f18a986f612f4291400914b24351d52f3d8502e64b03381db74fbb444493012"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-cli-0.13.0-linux-amd64.tar.gz"
      sha256 "82b2b92891f4b51344facfa9f917f067a926453315c6bb87d1f02294635fc4ec"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
