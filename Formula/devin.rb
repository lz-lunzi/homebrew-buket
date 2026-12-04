class Devin < Formula
  desc "Devin's native CLI for collaborating with the Devin AI software engineer"
  homepage "https://devin.ai"

  livecheck do
    url "https://static.devin.ai/cli/current/manifest.json"
    strategy :json do |json|
      json["version"]
    end
  end

  # 静态 CDN 分发（非 GitHub releases），tarball 内含 bin/devin + share/man + share/devin/docs。
  on_macos do
    on_arm do
      url "https://static.devin.ai/cli/3000.16.16/devin-3000.16.16-aarch64-apple-darwin.tar.gz"
      sha256 "67d056d3a49de614b63364651c0689ed740f70ec7a514cc81fba0821f49e8875"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.16.16/devin-3000.16.16-x86_64-apple-darwin.tar.gz"
      sha256 "f59e98fa3ab0c3544d528fc25bd62e3b7993bbbbd2eabce56fc833bec022059e"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.16.16/devin-3000.16.16-aarch64-unknown-linux.tar.gz"
      sha256 "bfec88bd4d63fc91531b56f18567d07bf6553e57685b24ee26a48457e0040939"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.16.16/devin-3000.16.16-x86_64-unknown-linux.tar.gz"
      sha256 "1cb9f1395caa1b430154fd8c9420d1f174d5b6a4fa211f472a4bfe957bc84c45"
    end
  end

  def install
    bin.install "bin/devin"
    man1.install Dir["share/man/man1/*.1"]
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/devin version")
  end
end
