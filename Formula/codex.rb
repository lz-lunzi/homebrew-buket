class Codex < Formula
  desc "OpenAI's coding agent that runs in your terminal"
  homepage "https://github.com/openai/codex"
  url "https://github.com/openai/codex/releases/download/rust-v0.162.1/codex-x86_64-unknown-linux-musl.tar.gz"
  version "0.162.1"
  sha256 "86f268d81b898f3e144c5ecff2ad2fda2c5802e042d6195b72538fe0fa125057"
  license "Apache-2.0"

  livecheck do
    url :stable
    regex(/rust-v?(\d+(?:\.\d+)+)/i)
    strategy :github_latest
  end

  depends_on :linux

  # GitHub release tarball；tar 内为单个 target-triple 命名的二进制。
  on_linux do
    on_arm do
      url "https://github.com/openai/codex/releases/download/rust-v0.162.1/codex-aarch64-unknown-linux-musl.tar.gz"
      sha256 "bf3ca2719f1143b1440fbd85c149379e696c782c50ad7991f8bfcec60b2600c1"
    end
  end

  def install
    bin.install Dir["codex-*"].first => "codex"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/codex --version")
  end
end
