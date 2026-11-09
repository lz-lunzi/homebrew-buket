class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.8.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.1/multica-cli-0.8.1-darwin-arm64.tar.gz"
      sha256 "d7737360df06c05a547072755e3f3fe0e4d51a1bf4e4a4890d6b105ffc38a976"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.1/multica-cli-0.8.1-darwin-amd64.tar.gz"
      sha256 "8f6b9be3145d0c7e5d15462eaa08c0413318c31e6bae8047ef6595ddb34632ae"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.1/multica-cli-0.8.1-linux-arm64.tar.gz"
      sha256 "d108759269ccc8c7833f08bc2f1412c916d21f4dde99822d31a762f1ccc5dbd3"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.8.1/multica-cli-0.8.1-linux-amd64.tar.gz"
      sha256 "38790b3c2da8a4f2916a4e772482786268187109741bdb8a8ab61f7c73fda0a0"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
