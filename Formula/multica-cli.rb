class MulticaCli < Formula
  desc "Multica CLI — local agent runtime and management tool for the Multica platform"
  homepage "https://github.com/multica-ai/multica"
  license "Apache-2.0"
  version "0.6.1"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.1/multica-cli-0.6.1-darwin-arm64.tar.gz"
      sha256 "f2cc3ef1a142bbf5f419d625cd98323602ca96007b4b29f2e0068439be32a2e9"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.1/multica-cli-0.6.1-darwin-amd64.tar.gz"
      sha256 "0d0bb254c0c7b8b5833308a0ca81be59218396182e493d1645e607e496c3f99d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.1/multica-cli-0.6.1-linux-arm64.tar.gz"
      sha256 "8160423517067fe275fc8392b592dad283b59a7d3c3cd5ad188565a52438ea62"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.1/multica-cli-0.6.1-linux-amd64.tar.gz"
      sha256 "53ee75577a9194532c7d11b9ea65d2851374f3f674bbcb70266c9acee50e8bfc"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
