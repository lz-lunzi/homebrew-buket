class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b12"
  license "MIT"

  # 便携二进制包：自带 Python/Tcl-Tk runtime 与打包签名，禁止 Homebrew 重定位 Mach-O。
  # bottle block 让 skip_relocation 生效，绕过 fix_dynamic_linkage；
  # bottle 就是官方原版 zip 的 repackage，未做任何重定位，hash 对应 tap Release 中的资产。
  bottle do
    root_url "https://github.com/lz-lunzi/homebrew-buket/releases/download/octop-1.0.3b11"
    sha256 cellar: :any_skip_relocation, arm64_sonoma: "649f10411b1e2ceba6e269136c924358538f4d35471b63adc6cacb4fdac3bb35"
  end

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b12/Octop-portable-linux-amd64-1.0.3b12.zip"
  sha256 "17f2fb9841d16862743b51c56bb40560f5e9af1a5a004f5d1b70a4efc587ba2d"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b12/Octop-portable-darwin-arm64-1.0.3b12.zip"
      sha256 "ebee4d61f4d3e10f065fa58d6b9260dcacbf627432f41af6a9052511f0cfab87"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b12/Octop-portable-linux-arm64-1.0.3b12.zip"
      sha256 "3b91fa4f214c0e45de287ee995e7da0acb4faab61e548f9061df220a82087aac"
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
