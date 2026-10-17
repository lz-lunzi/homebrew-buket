class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.6.3"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-cli-0.6.3-darwin-arm64.tar.gz"
      sha256 "c0124613b6727e8db6f21dbcac460d1dc3a54b6b8b6203177074a8fcea898e18"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-cli-0.6.3-darwin-amd64.tar.gz"
      sha256 "b83b689517364d6f1b09634cdd17aa0cac4cd8628085c05d46bc519084df60eb"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-cli-0.6.3-linux-arm64.tar.gz"
      sha256 "09076f0eca35ebe8612f3b078d8e02f68586646ef42a298184030b52ac9851d5"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-cli-0.6.3-linux-amd64.tar.gz"
      sha256 "7776d7298d47e0c7c3c12536d28cf6de63419c09979e2ab7fa9bbe466333d517"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
