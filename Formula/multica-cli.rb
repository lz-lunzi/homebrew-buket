class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.16.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.1/multica-cli-0.16.1-darwin-arm64.tar.gz"
      sha256 "1850793494939b5985165213d99558331c00a611efb4ac94264ec1e4eccf9042"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.1/multica-cli-0.16.1-darwin-amd64.tar.gz"
      sha256 "2985231fd8cbc38d2b9503f2bef18ad84a741fe311646c39bebd3904e8ed086e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.1/multica-cli-0.16.1-linux-arm64.tar.gz"
      sha256 "3f8c78a18682105860e498ff7cd1c8ea2ac7a8b6618bd1a1c86a2f5a88d0b49c"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.16.1/multica-cli-0.16.1-linux-amd64.tar.gz"
      sha256 "937acb704fc6c4f8012e12b30c3acfb60e7cb8c8580dbef9a14e7bfdf5c968bf"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
