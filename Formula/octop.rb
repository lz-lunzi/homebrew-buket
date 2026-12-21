class Octop < Formula
  desc "Self-hosted AI assistant with multi-user, multi-agent support (portable)"
  homepage "https://github.com/TencentCloud/Octop"
  version "1.0.3b13"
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
  url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b13/Octop-portable-linux-amd64-1.0.3b13.zip"
  sha256 "bd48af72622ae9ff5e81f71cb6843e99d2cb13bedce222fb304ebbe3c310670c"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    # 官方仅提供 Apple Silicon 构建；Intel Mac 明确拒绝而非报缺失 URL
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b13/Octop-portable-darwin-arm64-1.0.3b13.zip"
      sha256 "a1bd5471011f33bd2da0bc3af7d57cdf071ef1bbaa7568b28f379ddd621737fe"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/TencentCloud/Octop/releases/download/v1.0.3b13/Octop-portable-linux-arm64-1.0.3b13.zip"
      sha256 "4fd97e9730fac52eaa8d32da124ad1dcd436bdf6ea786443f13315fa55681e2f"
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
