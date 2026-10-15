class MulticaCli < Formula
  desc "Multica CLI — local agent runtime and management tool for the Multica platform"
  homepage "https://github.com/multica-ai/multica"
  license "Apache-2.0"
  version "0.6.2"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-cli-0.6.2-darwin-arm64.tar.gz"
      sha256 "fc6651c46bfe11724d38f8cfea4bf421d8c61d00e9cfc3e7766d20b992694f31"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-cli-0.6.2-darwin-amd64.tar.gz"
      sha256 "12fc101c085905c3af2cfe7fb8006f3987c7d1b3dbab7f4b9e8e25727d80a7e6"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-cli-0.6.2-linux-arm64.tar.gz"
      sha256 "594a2638fe37fa22e259df797e5ade546c2a21269c2011acc7246d90f3b3919e"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-cli-0.6.2-linux-amd64.tar.gz"
      sha256 "e6cd7cb186daea93ab3699c4df70a744613c44a007d95c5a1eab2bafacedffad"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
