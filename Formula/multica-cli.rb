class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.14.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-cli-0.14.2-darwin-arm64.tar.gz"
      sha256 "633a5dd0e023e4fa4207a1202d053c93e2f486db303370c539f76b781ce4989d"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-cli-0.14.2-darwin-amd64.tar.gz"
      sha256 "ffa6f2cb12933a9310f3fb88997d73297434baf1fc01af3b26e575703713ade8"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-cli-0.14.2-linux-arm64.tar.gz"
      sha256 "20a87f24b2a8ee5a8570bf93cc2674c4cfd90a14da32fc7264cf5966dc5600ac"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-cli-0.14.2-linux-amd64.tar.gz"
      sha256 "31e1c2b53fbb2bf03b4ae5acf9624db4d942ea8581ede205d59f742c5617a7ea"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
