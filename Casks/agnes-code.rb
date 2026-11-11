cask "agnes-code" do
  version "1.1.4"
  # 官方只发 electron-updater 的 sha512（latest-mac.yml），且 yml 里仅有 zip 的
  # 校验值，dmg 无任何官方哈希；cask 仅支持 sha256。按 AGENTS「校验值获取
  # （禁止下载算哈希）」用 :no_check，不本地下载计算，完整性由版本 feed +
  # bucket 侧官方 sha512 校验保证。
  sha256 :no_check

  # 官方 homebrew/cask 无此包；本 tap 维护。
  # CDN 只有 unversioned latest 固定路径，版本/sha256 的 bump 由
  # homebrew/scripts/update_agnes.rb 负责。
  url "https://cos-agnes-code.agnes-ai.cn/release-cn/latest/AgnesCode.dmg"
  name "Agnes Code"
  desc "AI coding desktop app connecting local projects, expert modes, skills and MCP"
  homepage "https://agnes-ai.cn/agnescode"

  livecheck do
    skip "No versioned URLs; see homebrew/scripts/update_agnes.rb"
  end

  auto_updates true
  depends_on macos: :monterey

  app "AgnesCode.app"

  zap trash: [
    "~/Library/Application Support/AgnesCode",
    "~/Library/Caches/com.agnes.code",
    "~/Library/HTTPStorages/com.agnes.code",
    "~/Library/Preferences/com.agnes.code.plist",
    "~/Library/Saved Application State/com.agnes.code.savedState",
  ]
end
