cask "p2wlan" do
  arch arm: "arm64", intel: "x64"

  version "1.0.3"
  sha256 arm:   "996d831471120eec50279be5bbce2b07d19a6c00310a95764a6ea4f34d8597f0",
         intel: "b434d89d5314767fe363e3e6e8009d3b02fe0723302c1b4ba4becb6b36bc9de5"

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
