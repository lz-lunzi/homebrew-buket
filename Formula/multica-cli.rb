class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.14.3"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.3/multica-cli-0.14.3-darwin-arm64.tar.gz"
      sha256 "6d3ee9d91fd651cef857e2ec83c659f2bcb67d25035d9326897a8aff2e25be5f"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.3/multica-cli-0.14.3-darwin-amd64.tar.gz"
      sha256 "7423531e003636651da9169933ae3842a919dcd0ff81f8f1b799a131b2ff8b47"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.3/multica-cli-0.14.3-linux-arm64.tar.gz"
      sha256 "f25a28790ba16d415addef49ba9138a7dca085e825f049edc3cf4a23fb4b9973"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.3/multica-cli-0.14.3-linux-amd64.tar.gz"
      sha256 "8b68e98a60b5e29c49808e49ffbab333ec7e434147874aa7d111ef13659c3ab9"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
