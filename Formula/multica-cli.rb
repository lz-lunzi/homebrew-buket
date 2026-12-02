class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.14.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-cli-0.14.0-darwin-arm64.tar.gz"
      sha256 "68afa5caf2830d9c88c6e8c4b38d6b44356d7cb16c911af2a7e9f589dd3ff87a"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-cli-0.14.0-darwin-amd64.tar.gz"
      sha256 "524493d3c5323c91b2004f7b4c21314cf946c7a49026a2415d9f77dba229adac"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-cli-0.14.0-linux-arm64.tar.gz"
      sha256 "1fd098d4841195771daad0c7867184163f7e8ca4b2471c4358c6aba9ff7b0516"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-cli-0.14.0-linux-amd64.tar.gz"
      sha256 "837440568d0b50220ef60647a8415546893ce6d75e0faede6d3a9be5aee36170"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
