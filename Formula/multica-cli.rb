class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.8.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.0/multica-cli-0.8.0-darwin-arm64.tar.gz"
      sha256 "cb649675794aacbf97163da87399da5524bb43cff31c9819dc1ac717adfa6a27"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.0/multica-cli-0.8.0-darwin-amd64.tar.gz"
      sha256 "40eebf036c9032317f492a62a9266d10ff32bb0354982b16430461619945d923"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.0/multica-cli-0.8.0-linux-arm64.tar.gz"
      sha256 "66b5a7d1a1e9d286358097187fc8c37e6128b9ba090407cc4b78062822fc595e"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.0/multica-cli-0.8.0-linux-amd64.tar.gz"
      sha256 "d6af3d0024344ee8f51d4c58acbabb8aeb7eea7fd13e5ccb65ac67d8fc84e53c"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
