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
      url "https://static.devin.ai/cli/3000.18.13/devin-3000.18.13-aarch64-apple-darwin.tar.gz"
      sha256 "c917e3f7e070fa4166ef56caef1797e8298e40003c747079a639c97dbb26440a"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.18.13/devin-3000.18.13-x86_64-apple-darwin.tar.gz"
      sha256 "3641e2a8815b182fecbfb0ad172456d35bcaf33e87122e754c7aef116d32d30b"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.18.13/devin-3000.18.13-aarch64-unknown-linux.tar.gz"
      sha256 "b21fd1d1fb0f00bdc05adb81cd9e0ef535e96ae35ca8a3f7ade008b7391b400f"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.18.13/devin-3000.18.13-x86_64-unknown-linux.tar.gz"
      sha256 "1edcb419fd3b1327624c2458d7d08db653a7619a6b57831076a7fe6c89f3589d"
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
