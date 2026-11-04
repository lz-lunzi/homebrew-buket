cask "astudio" do
  version "3.5.5"
  # 官方 releases/latest API 只发布 sha512，cask 仅支持 sha256；
  # 按 AGENTS「校验值获取（禁止下载算哈希）」不本地下载计算，用 :no_check，
  # 完整性由版本化 URL + 官方 sha512 保证（bucket/astudio.json 侧已做校验）。
  sha256 :no_check

  url "https://astudio-cdn.xf-yun.com/downloads/astroncode_package/AStudio-#{version}-arm64.dmg"
  name "AStudio"
  desc "讯飞 AStudio，全场景 AI 生产力工作台"
  homepage "https://agent.xfyun.cn/"

  livecheck do
    url "https://agent.xfyun.cn/xingchen-studio/client/releases/latest"
    strategy :json do |json|
      item = Array(json).find { |i| i["platform"] == "mac" }
      item["version"] if item
    end
  end

  depends_on macos: :big_sur

  app "AStudio.app"

  zap trash: [
    "~/Library/Application Support/AStudio",
    "~/Library/Caches/cn.xfyun.acode",
    "~/Library/Preferences/cn.xfyun.acode.plist",
    "~/Library/Saved Application State/cn.xfyun.acode.savedState",
  ]
end
