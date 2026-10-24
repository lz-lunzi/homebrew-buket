class P2wlan < Formula
  desc "P2P virtual LAN GUI for remote devices, rooms, and NAT traversal"
  homepage "https://github.com/yhan-sun/p2wlan"
  url "https://github.com/yhan-sun/p2wlan/releases/download/v0.1.170/p2wlan-linux-x64.tar.gz"
  sha256 "45357f25444e559ab94b8bec300ac27ffee9cda50f9afa1a9241e38517543b65"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux
  depends_on arch: :x86_64

  def install
    # Flutter bundle: keep the binary beside data/ and lib/ so the engine
    # resolves its assets and native plugins.
    libexec.install Dir["*"]
    (bin/"p2wlan-gui").write_env_script libexec/"p2wlan_flutter_client", {}

    (share/"applications/com.p2wlan.diagnostics.desktop").write <<~EOS
      [Desktop Entry]
      Type=Application
      Name=P2WLAN
      Exec=#{opt_bin}/p2wlan-gui %u
      Icon=network-workgroup
      Terminal=false
      Categories=Network;
      MimeType=x-scheme-handler/p2wlan;
      StartupWMClass=com.p2wlan.diagnostics
    EOS
  end

  def caveats
    <<~EOS
      P2WLAN 桌面客户端需要 TUN 设备，连接网络时需要管理员权限。

      启动：
        p2wlan-gui

      纯 CLI / daemon 版本用单独公式：
        brew install lz-lunzi/buket/p2wlan-cli

      不要运行 `p2wlan update`（仅 CLI 有该命令）覆盖 Homebrew 管理的文件；
      统一用 `brew upgrade` 升级。
    EOS
  end

  test do
    assert_path_exists libexec/"p2wlan_flutter_client"
    assert_path_exists libexec/"p2wlan-daemon"
  end
end
