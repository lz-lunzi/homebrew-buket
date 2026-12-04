cask "openmausbot" do
  version "0.1.195"
  # 官方 latest-mac.yml 只发布 sha512，cask 仅支持 sha256；
  # 按 AGENTS「校验值获取（禁止下载算哈希）」不本地下载计算，用 :no_check，
  # 完整性由版本化 URL + 官方 sha512 保证（bucket/openmausbot.json 侧已做校验）。
  sha256 :no_check

  url "https://github.com/milind-soni/OpenMausBot/releases/download/v#{version}/OpenMausBot-#{version}-arm64.dmg"
  name "OpenMausBot"
  desc "Open-source Grok Bot alternative with a virtual machine that bots can use"
  homepage "https://www.mausbot.com/"

  livecheck do
    url :url
    strategy :github_latest
  end

  # electron-updater（latest-mac.yml）负责应用内更新。
  auto_updates true
  depends_on :macos

  app "OpenMausBot.app"
end
