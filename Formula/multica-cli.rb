class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.17.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.2/multica-cli-0.17.2-darwin-arm64.tar.gz"
      sha256 "0d429cea702b0847bfe5b17785ca014254053759c70f2d97567ed9a9e3f2494a"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.2/multica-cli-0.17.2-darwin-amd64.tar.gz"
      sha256 "0ad1bdbe278477db1235a053d7fb0b257c3ed186ff00c0c9f522ca1272f4c240"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.2/multica-cli-0.17.2-linux-arm64.tar.gz"
      sha256 "2234f37b83cb5680c4e8add35a4f5b00a36428b8c431d8519af4643032f5e865"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.2/multica-cli-0.17.2-linux-amd64.tar.gz"
      sha256 "0206957f9cee78fb0747952fc8db7b194dd296ebb7abc6f4ce409c90fdf0ab8b"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
