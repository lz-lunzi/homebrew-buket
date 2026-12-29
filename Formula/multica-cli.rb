class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.19.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.0/multica-cli-0.19.0-darwin-arm64.tar.gz"
      sha256 "b44300d9048932a14efb00ed31941b0101f114b8774da31625b3af6a5d17e782"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.0/multica-cli-0.19.0-darwin-amd64.tar.gz"
      sha256 "618c491b0baf820954b543b0a461b606d7baf3aadb73eae2604d56b6a0645a00"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.0/multica-cli-0.19.0-linux-arm64.tar.gz"
      sha256 "359d47f9712e31ddf95dc1400ed0c6899ff57f678bf34f998f6134515e062ad5"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.19.0/multica-cli-0.19.0-linux-amd64.tar.gz"
      sha256 "a15ba9d46ad681005b64e89d897d2938aaed67f02064ec327392e3cbb279b88f"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
