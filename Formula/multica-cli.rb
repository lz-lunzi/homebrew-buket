class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.8.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.2/multica-cli-0.8.2-darwin-arm64.tar.gz"
      sha256 "ba3010e1e59b344219fb40664120732864916b9b00c164bbf009f82f2265e611"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.2/multica-cli-0.8.2-darwin-amd64.tar.gz"
      sha256 "b1f5aab041c317b90c16b740b466674e30c7656e43c82bff7ee137db7ecff96b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.2/multica-cli-0.8.2-linux-arm64.tar.gz"
      sha256 "6cc1bf1bc8093ffe9ec6c791c9c6af4e5f02e4fa5e344eb5f6bf7b6f053f90c3"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.2/multica-cli-0.8.2-linux-amd64.tar.gz"
      sha256 "f8331d66cb4b118550f8a88385bd0a7a504e8407a8a3bc357dccdb41fc226bc6"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
