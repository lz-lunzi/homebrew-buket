class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b9"
  license "MIT"

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b9/Octop-portable-linux-amd64-1.0.3b9.zip"
  sha256 "94735a5d11b6693ef2cb3e272f76a8a0b40903880e28bd322663a02fef69f093"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b9/Octop-portable-darwin-arm64-1.0.3b9.zip"
      sha256 "389cbb2c685f07a6e286aaa223b726dc836f3f983b84a64a541f9a2fa5c96c52"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b9/Octop-portable-linux-arm64-1.0.3b9.zip"
      sha256 "00db1e96b13cbc50913dc49f66fb0d88e857ff947246eb333cee4df2cd9955b2"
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
