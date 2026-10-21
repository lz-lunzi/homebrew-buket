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
      url "https://static.devin.ai/cli/3000.11.92/devin-3000.11.92-aarch64-apple-darwin.tar.gz"
      sha256 "6047392212ce073ede2724d84246cc04dd47811a1d1e2084eee7252703940ac1"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.11.92/devin-3000.11.92-x86_64-apple-darwin.tar.gz"
      sha256 "59cf4576f0b345f89db248f99a82562d2ed7a189f7ce2a3273fb5374a749e7ac"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.11.92/devin-3000.11.92-aarch64-unknown-linux.tar.gz"
      sha256 "881e83b0df06dd57a307004e299407c2c3745f288546e0a339a67fbebe7cb6c0"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.11.92/devin-3000.11.92-x86_64-unknown-linux.tar.gz"
      sha256 "2d829139682e038cf122510f1170eee3d7060bcc7ebf92445cbc5d28c9fbcfa0"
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
