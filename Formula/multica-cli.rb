class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.11.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.11.0/multica-cli-0.11.0-darwin-arm64.tar.gz"
      sha256 "948210032a7dfafda1b31b3552f6fd9343981db73183529c649ee6c3c2d99a1d"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.11.0/multica-cli-0.11.0-darwin-amd64.tar.gz"
      sha256 "64444d8e833412a905fafff09b3d28503c471952f8962e531216a6d928d264d7"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.11.0/multica-cli-0.11.0-linux-arm64.tar.gz"
      sha256 "924b34eeee4a1680c4e72853b45de1ce6a33f3a84d5c98a8963d8ccaa398feb1"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.11.0/multica-cli-0.11.0-linux-amd64.tar.gz"
      sha256 "0d5150c8257d814c29b82e091d2da393deb5fc0306d8c391fda66c557e0993ea"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
