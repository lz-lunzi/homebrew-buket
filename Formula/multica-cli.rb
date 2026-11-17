class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.10.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.10.0/multica-cli-0.10.0-darwin-arm64.tar.gz"
      sha256 "ddf7a6f7f59f90bf844edff92428e45affa0a80a40b93bed86ab9218d297c9f7"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.10.0/multica-cli-0.10.0-darwin-amd64.tar.gz"
      sha256 "e8eba90e295ab00ad8accd3cc4851a895335abe7e8846dfa8b9d7685f4ef00ab"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.10.0/multica-cli-0.10.0-linux-arm64.tar.gz"
      sha256 "7ea1e7862e3cdeb02c7ed6eb2518a0aa4caafe5a47c60e3857cc07b7d19d4a72"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.10.0/multica-cli-0.10.0-linux-amd64.tar.gz"
      sha256 "bbb3b89ddc44dcbfbef11a0f6ce17bcf4b8ca951d21bb14e77a907b68f4cc1a7"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
