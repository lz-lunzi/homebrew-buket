class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.2b9"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.2b9/Octop-portable-darwin-arm64-1.0.2b9.zip"
      sha256 "433cde4235195e2fd1844667ef3b68d1f1ae66d551a89bfb146ca6e3bfae38bf"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.2b9/Octop-portable-linux-arm64-1.0.2b9.zip"
      sha256 "a55d70e508ab3fe89b0a278c96a28d3b5586f7ccc99f2a220d42486959fb4e07"
    end
    on_intel do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.2b9/Octop-portable-linux-amd64-1.0.2b9.zip"
      sha256 "81d2f8e13e30deee6fdc53e0ede83761151ebee0aac355245eff959fe4851e13"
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
