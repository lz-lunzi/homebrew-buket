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
      url "https://static.devin.ai/cli/3000.16.11/devin-3000.16.11-aarch64-apple-darwin.tar.gz"
      sha256 "3bd0baf7150ee0205d251ee0e0b8f58958aae2c7b64e0de0b28b1555550dbbea"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.16.11/devin-3000.16.11-x86_64-apple-darwin.tar.gz"
      sha256 "b07aaa3776eda95d3b65bcf3c79d1459f1f6686746262545543496aca96d660a"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.16.11/devin-3000.16.11-aarch64-unknown-linux.tar.gz"
      sha256 "eb95587532582159881817e9e88487a01c9e8384240ccfe1636edc0dfe24c676"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.16.11/devin-3000.16.11-x86_64-unknown-linux.tar.gz"
      sha256 "b63cb5a5f6e9fbd9405c97c5b3064c47fe6c86e5d3cab3e84b21538a36e893e8"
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
