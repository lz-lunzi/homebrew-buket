class P2wlanCli < Formula
  desc "CLI and daemon for the P2WLAN P2P virtual LAN"
  homepage "https://github.com/yhan-sun/p2wlan"
  url "https://github.com/yhan-sun/p2wlan/releases/download/v0.1.172/p2wlan-linux-x64-cli.tar.gz"
  sha256 "7641d92c4c6421767d318800a15e163f211817790721b3c50a3faf8fcb0a6e9d"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/yhan-sun/p2wlan/releases/download/v0.1.172/p2wlan-linux-arm64-cli.tar.gz"
      sha256 "a9a3cea020ec4f4c79c1e34fea4d1e9b4a09d795860e3af04148ecb1664aea85"
    end
  end

  def install
    bin.install "p2wlan", "p2wlan-daemon"
    # Upstream ships a hardened unit template; keep it available without
    # installing a system service behind the user's back.
    (share/"p2wlan").install "systemd/p2wlan-daemon.service"
  end

  def caveats
    <<~EOS
      CLI 的服务端地址、登录和配置操作不要加 sudo：
        p2wlan config set control https://control.example.com
        p2wlan login -u your-name
        p2wlan up

      需要 TUN / 路由权限时，`p2wlan up` 会自行提权。
      systemd 单元模板：#{opt_share}/p2wlan/p2wlan-daemon.service

      不要运行 `p2wlan update` 覆盖 Homebrew 管理的文件；
      统一用 `brew upgrade p2wlan-cli` 升级。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/p2wlan --version")
    assert_path_exists bin/"p2wlan-daemon"
  end
end
