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
      url "https://static.devin.ai/cli/3000.18.2/devin-3000.18.2-aarch64-apple-darwin.tar.gz"
      sha256 "3a2952389d27a556a68e197db58ecd4d1c642a660276ee3c32cb7fcdc0961b28"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.18.2/devin-3000.18.2-x86_64-apple-darwin.tar.gz"
      sha256 "4a2551003cc6e6ea2f2952ee16629e4016855a684735cc9dfd8bc66c540b7459"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.18.2/devin-3000.18.2-aarch64-unknown-linux.tar.gz"
      sha256 "e882c8fec54338cbb93cbe1c56e3d6c107c7c620d07f3f983ba7d3dc2990c2eb"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.18.2/devin-3000.18.2-x86_64-unknown-linux.tar.gz"
      sha256 "62ce560074330aee1276a6823c1793660f040e91ecd3b289fbf70f8bcc8fe8a4"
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
