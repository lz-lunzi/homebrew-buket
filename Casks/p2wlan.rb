cask "p2wlan" do
  arch arm: "arm64", intel: "x64"

  version "0.1.171"
  sha256 arm:   "0ff0995b7906c21cbb741b1d99cfb88da8ed9e9c717f98fc190064eb1ef1516e",
         intel: "f6d37854a8e2f7cfe0aeb9a1e9568e0fbfd66d10a437443ae634a91b137d39bc"

  url "https://github.com/yhan-sun/p2wlan/releases/download/v#{version}/p2wlan-macos-#{arch}.dmg"
  name "P2WLAN"
  desc "P2P virtual LAN for remote devices, rooms, and NAT traversal"
  homepage "https://github.com/yhan-sun/p2wlan"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :monterey

  app "P2WLAN.app"

  uninstall quit:      "com.p2wlan.client",
            launchctl: "io.p2wlan.desktop.login-startup"

  zap trash: [
    "~/Library/Application Support/p2wlan",
    "~/Library/Application Support/p2wlan-client",
    "~/Library/Caches/com.p2wlan.client",
    "~/Library/HTTPStorages/com.p2wlan.client",
    "~/Library/LaunchAgents/io.p2wlan.desktop.login-startup.plist",
    "~/Library/Logs/p2wlan",
    "~/Library/Preferences/com.p2wlan.client.plist",
    "~/Library/Saved Application State/com.p2wlan.client.savedState",
  ]

  caveats <<~EOS
    P2WLAN 使用 ad-hoc 签名、未做 Apple 公证。若 macOS 阻止启动：
      xattr -cr /Applications/P2WLAN.app

    连接虚拟网络需要 TUN 设备和管理员授权。升级统一用 `brew upgrade --cask p2wlan`；
    应用内“检查更新”只会打开 GitHub Release 页面，不会自动替换文件。
  EOS
end
