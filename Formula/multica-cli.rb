class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.9.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.9.0/multica-cli-0.9.0-darwin-arm64.tar.gz"
      sha256 "107cfffef0ff871388d9ec7110f664f6e90392cf9bba92b0bdea672d7fa9f343"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.9.0/multica-cli-0.9.0-darwin-amd64.tar.gz"
      sha256 "3c7a88447b8699129672178965f48a00de2b0abdce29bbbfa88cd538f959bc9c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.9.0/multica-cli-0.9.0-linux-arm64.tar.gz"
      sha256 "c61dfab02db9439bbede9a561b4d1767dc2225d512cfe8689c6a8eddf4200237"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.9.0/multica-cli-0.9.0-linux-amd64.tar.gz"
      sha256 "f9689733e715d07e16339ea26bf2c6ee9211c0a4934633ba91a3998f31a8798f"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
