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
      url "https://static.devin.ai/cli/3000.17.16/devin-3000.17.16-aarch64-apple-darwin.tar.gz"
      sha256 "0aba8924136a5c7ed5eb88b7ea8961e10433061a4e8b4aa6bf8cf9dba2caa54f"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.17.16/devin-3000.17.16-x86_64-apple-darwin.tar.gz"
      sha256 "dd48025245de332a6b41798ce92229fa1ac19c788286f10ab77f6d1c48b24c35"
    end
  end

  on_linux do
    on_arm do
      url "https://static.devin.ai/cli/3000.17.16/devin-3000.17.16-aarch64-unknown-linux.tar.gz"
      sha256 "1e79ca5f3ecb7d122c701d26d5dfd61fa43d1d5e831e83c6726c5e2a0f997cde"
    end
    on_intel do
      url "https://static.devin.ai/cli/3000.17.16/devin-3000.17.16-x86_64-unknown-linux.tar.gz"
      sha256 "5cba0c2d804949ef864fc6933efd61fddfd0b413fbc4d66e8c9a966895f6b9f1"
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
