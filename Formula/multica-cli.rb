class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.7.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.2/multica-cli-0.7.2-darwin-arm64.tar.gz"
      sha256 "d1a7286f8798cc4b28e0e0499d35e7657f7dde24806ce627a380ab7e4db64d92"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.2/multica-cli-0.7.2-darwin-amd64.tar.gz"
      sha256 "9d0e86983b658a07392ab34b6d6cfa3fb38978599200afdb0596cc56ecf158ac"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.2/multica-cli-0.7.2-linux-arm64.tar.gz"
      sha256 "0d7cdda2bc148c458c360524446f53c7f78efe14bb96b81960f5b6bcb2443756"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.2/multica-cli-0.7.2-linux-amd64.tar.gz"
      sha256 "5216eb619d5c2a244eeb0621711df9376a9c69cf757d8c133daf452d92d36007"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
