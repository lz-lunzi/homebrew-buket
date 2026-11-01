cask "hifox" do
  version "0.4.480"
  sha256 "c3e78ece49684504b18615163f11682ab47c8cae56878c080863a45873ebc65b"

  # 官方 homebrew/cask 无此包（formulae.brew.sh 404）；本 tap 维护。
  url "https://file-assets.hifox.com/download/HiFox-#{version}-arm64.dmg"
  name "HiFox"
  desc "AI-native collaboration platform connecting teams with AI Agents"
  homepage "https://hifox.com/"

  # 无公开版本 feed：应用内更新走私有 API（/updates/v1/desktop/），
  # 官网只有 unversioned latest 压缩包。版本 bump 由 homebrew/scripts/update_hifox.rb 负责。
  livecheck do
    skip "No public version API; see homebrew/scripts/update_hifox.rb"
  end

  auto_updates true
  depends_on macos: :monterey

  app "HiFox.app"

  zap trash: [
    "~/Library/Application Support/@hifoxdesktop-updater",
    "~/Library/Application Support/HiFox",
    "~/Library/Caches/cn.hifox.app",
    "~/Library/Caches/cn.hifox.app.ShipIt",
    "~/Library/HTTPStorages/cn.hifox.app",
    "~/Library/Preferences/cn.hifox.app.plist",
    "~/Library/Saved Application State/cn.hifox.app.savedState",
  ]
end
