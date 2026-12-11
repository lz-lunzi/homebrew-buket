class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.15.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.15.0/multica-cli-0.15.0-darwin-arm64.tar.gz"
      sha256 "1a2e17c7ca9688d9bc737e0a99d3f93a89ded324458e4f5f39f8fed6581c17e8"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.15.0/multica-cli-0.15.0-darwin-amd64.tar.gz"
      sha256 "b532efe41eeb9f8f28efff603e9c6d018b0264a5a790a2c219b9b94f973cdcaf"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.15.0/multica-cli-0.15.0-linux-arm64.tar.gz"
      sha256 "867bb7a3e12ee74da81333794b7939acaac56cf7c6ef017357126e17cc503fdd"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.15.0/multica-cli-0.15.0-linux-amd64.tar.gz"
      sha256 "76bc8c7d12d272103516e3a9baae6cda901d1b6807f2066f86c2c5c0b7c73519"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
