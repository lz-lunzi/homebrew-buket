class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.17.4"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.4/multica-cli-0.17.4-darwin-arm64.tar.gz"
      sha256 "c6fb7c5f4c6b9e9043c23f6ff4ecda63f7f86848740841cd62329e92fa1fcd0b"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.4/multica-cli-0.17.4-darwin-amd64.tar.gz"
      sha256 "44198a92f66c8d6d0ef78ace6e51640336f02ada51ae2eb3876cd6fac06ffc25"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.4/multica-cli-0.17.4-linux-arm64.tar.gz"
      sha256 "85b5afcaba26e1006a4250a758f1a9e5f9787afb9a94937d9ea07cd3a62e26ef"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.17.4/multica-cli-0.17.4-linux-amd64.tar.gz"
      sha256 "4183a3b9c33d87f5f4c94748f74ddcbbcd11a8dd7590d1d69102381b8f1bf443"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
