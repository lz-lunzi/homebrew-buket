class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.7.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.0/multica-cli-0.7.0-darwin-arm64.tar.gz"
      sha256 "0e42f2387829a7137ff2cf7278731282b75f691272a02e4c7f958b5ac104b865"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.0/multica-cli-0.7.0-darwin-amd64.tar.gz"
      sha256 "7178d435f69507d05d91c6e3afb0b0976a30a5583134d1740137cbf3d24f69e1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.0/multica-cli-0.7.0-linux-arm64.tar.gz"
      sha256 "1d53f5711bd2465caadfeaa2fd4ad1d31c1c2587b8c717b240b46d576a732ca1"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.0/multica-cli-0.7.0-linux-amd64.tar.gz"
      sha256 "88afe0a4a1795dfd959f85764b94ef75f5639254fb77eecaa2e6528269b21bc7"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
