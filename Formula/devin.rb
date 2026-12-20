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
      url "https://static.devin.ai/cli/3000.17.27/devin-3000.17.27-aarch64-apple-darwin.tar.gz"
      sha256 "4ce1d19d770d69f70f07c52a10fabf3c96adbe9c1dafa7f33b5b48ab3610db64"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.17.27/devin-3000.17.27-x86_64-apple-darwin.tar.gz"
      sha256 "ef571c667c07a1936c53e7972aa0cf85895e0deb8ba221b3f11dff222335f12e"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.17.27/devin-3000.17.27-aarch64-unknown-linux.tar.gz"
      sha256 "c015a8051078adc7d76508ff505105cc7e79b1965d1303cc293a106ac17fbd7d"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.17.27/devin-3000.17.27-x86_64-unknown-linux.tar.gz"
      sha256 "bd0167ec46273de70bd95596b0afaee2b18cb695879529ec3de2702cc0715dc9"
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
