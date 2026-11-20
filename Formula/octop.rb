class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b7"
  license "MIT"

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b5/Octop-portable-linux-amd64-1.0.3b5.zip"
  sha256 "f8d803f1d7d3fed910500b23f96b28077e7a305e3107dcafd4fe00fda75d0766"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b7/Octop-portable-darwin-arm64-1.0.3b7.zip"
      sha256 "54d877db7cf4d2d9bc51377f36344a1a34d963db35bb4cf7dd400270713c2d5e"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b7/Octop-portable-linux-arm64-1.0.3b7.zip"
      sha256 "92c156b6772397eabf0b1c13df2fac5e0a59eea4339963ee13d03de87654080e"
    end
    on_intel do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b7/Octop-portable-linux-amd64-1.0.3b7.zip"
      sha256 "167ff5454a557da5c687bbe12bb76d86071b13d5bca31f35638e2670901bacf5"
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
