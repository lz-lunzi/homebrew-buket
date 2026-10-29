class MulticaCli < Formula
  desc "CLI for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.7.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.1/multica-cli-0.7.1-darwin-arm64.tar.gz"
      sha256 "a1f78965984fa0eacff331d67360da2cfc8298e9e97d5f136000b3e8682b1c9b"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.1/multica-cli-0.7.1-darwin-amd64.tar.gz"
      sha256 "aa06428eb15499dd131fd2e6853dbdda7a3a395a8056936df4d46043ecbb3094"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.1/multica-cli-0.7.1-linux-arm64.tar.gz"
      sha256 "68408bb78fbb8a350151c816bcddbdaf3cb1e6f9fed49f172acb7762b73b8b4a"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.7.1/multica-cli-0.7.1-linux-amd64.tar.gz"
      sha256 "ca530a57f64b57d4af95c3559748b1607097d934cdb031118cba16b6176dd624"
    end
  end

  def install
    bin.install "multica"
  end

  test do
    assert_match "multica", shell_output("#{bin}/multica version")
  end
end
