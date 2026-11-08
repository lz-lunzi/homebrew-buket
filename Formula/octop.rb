class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b4"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b4/Octop-portable-darwin-arm64-1.0.3b4.zip"
      sha256 "835c80bb11c27e41a17ecbf46cb701fcc7c59ff9fed250453c0b24c817d54ba4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b4/Octop-portable-linux-arm64-1.0.3b4.zip"
      sha256 "ff2ceef786814a91e8cbec7dbd37fb5a1825ceef03979e55358d4981a9ed1472"
    end
    on_intel do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b4/Octop-portable-linux-amd64-1.0.3b4.zip"
      sha256 "27c4635091bc0f58936b3b266fc2a720eced128f0d9f155f7b429f85d039a42b"
    end
  end

  def install
    # Portable zip layout: Octop-<plat>/{start.sh,runtime,packages,launch.py}
    # zip 只含一个顶层目录时，Homebrew stage 会把 cwd 切入该目录，
    # 因此优先匹配顶层目录，兜底用当前目录内容
    root = Dir["Octop-*"].first || "."
    libexec.install Dir[File.join(root, "*")]
    chmod 0755, libexec/"start.sh"
    (bin/"octop").write_exec_script libexec/"start.sh"
  end

  def caveats
    <<~EOS
      Octop portable — self-hosted AI assistant (multi-user, multi-agent).

      Start the server (dashboard at http://127.0.0.1:8088):
        octop

      Custom data dir / listen address:
        octop --home ~/octop-data --host 0.0.0.0 --port 8088

      Visit https://github.com/TencentCloud/Octop for documentation.
    EOS
  end

  test do
    assert_match "Octop green portable launcher", shell_output("#{bin}/octop -h")
  end
end
