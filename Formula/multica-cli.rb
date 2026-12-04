class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.14.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.1/multica-cli-0.14.1-darwin-arm64.tar.gz"
      sha256 "f952be53b012c70fc7d80ba253dd7bf5a92dfdf8d6c538947f03d297bde13df7"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.1/multica-cli-0.14.1-darwin-amd64.tar.gz"
      sha256 "36b7cef862460c5dfdaa8cf29c94d436d49bac6ecd054549da607446e3f7e06e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.1/multica-cli-0.14.1-linux-arm64.tar.gz"
      sha256 "049037b26b8db7c762229ed142b0e6f40aeaacd88c3b3da8b8a9759fa643963d"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.1/multica-cli-0.14.1-linux-amd64.tar.gz"
      sha256 "48969c8b75d12e8d833288286e4aaf0b51b234d8d52fdca1c1f3441c37751920"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
