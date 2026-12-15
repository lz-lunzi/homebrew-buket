class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.16.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.0/multica-cli-0.16.0-darwin-arm64.tar.gz"
      sha256 "364d46e6e3fb39cdd78a2f25eed74b91156b46c76400f6bf718344b866430dbd"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.0/multica-cli-0.16.0-darwin-amd64.tar.gz"
      sha256 "ab20f800f988855a90264635869546675d368e6106907e3788ad7112b58bf129"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.0/multica-cli-0.16.0-linux-arm64.tar.gz"
      sha256 "536afd2a9bde258447f68bbdf330ea46f6816ed34df3dbd1b881bcfac16e1dbe"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.0/multica-cli-0.16.0-linux-amd64.tar.gz"
      sha256 "5a9495b6559417721bfab7cb977c9f1c56324c9849a3c12cba46f0e004aab493"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
