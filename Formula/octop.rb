class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b3"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b3/Octop-portable-darwin-arm64-1.0.3b3.zip"
      sha256 "2ded3a6422637567019acfb7a27e0e251a582fcc886ff946640f2168dfca78d4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b3/Octop-portable-linux-arm64-1.0.3b3.zip"
      sha256 "c055c93378954a5a6da6b2f0c283051959638430c73cc116246ec8fa5e31c656"
    end
    on_intel do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b3/Octop-portable-linux-amd64-1.0.3b3.zip"
      sha256 "b3420a48fe7623f3e4c232f0e102852f1e33649c1206396462fff834d9003778"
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
