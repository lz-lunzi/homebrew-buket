class P2wlanCli < Formula
  desc "CLI and daemon for the P2WLAN P2P virtual LAN"
  homepage "https://github.com/yhan-sun/p2wlan"
  url "https://github.com/yhan-sun/p2wlan/releases/download/v0.1.171/p2wlan-linux-x64-cli.tar.gz"
  sha256 "3640838f0c8c2b9e0a9ee76a781cc3f9b7ffcef496623db5697fa71a811b8b89"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/yhan-sun/p2wlan/releases/download/v0.1.171/p2wlan-linux-arm64-cli.tar.gz"
      sha256 "839cd823047458688222bdc25c588b2ef186849c10a99b52375907f0bb7a1c9d"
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
