cask "workbuddy" do
  arch arm: "arm64", intel: "x64"

  version "5.11.3.43806934,ecace0f7"
  sha256 arm:   "26a9e617c30bff038efb651ee5fc8eec7c188c37ec0f32231726793302a91156",
         intel: "0e3764bb07c868a31ea367903bdbfc432a19578ab80b0e5563e01507d74355c7"

  url "https://download.codebuddy.cn/workbuddy/saas/darwin-#{arch}/WorkBuddy-darwin-#{arch}-#{version.csv.first}-#{version.csv.second}.zip"
  name "WorkBuddy"
  desc "AI-powered work assistant from Tencent"
  homepage "https://www.codebuddy.cn/"

  livecheck do
    # 不带 version= 参数：该参数会触发「限版本升级路径」（version=1.0.0 只给
    # 5.3.14），cask 曾因此长期卡在 5.3.14；裸平台名才返回最新版。
    url "https://www.workbuddy.cn/v2/update?platform=workbuddy-darwin-#{arch}"
    regex(%r{/WorkBuddy[._-]darwin[._-]#{arch}[._-]v?(\d+(?:\.\d+)+)-(\h+)\.zip}i)
    strategy :json do |json, regex|
      match = json["url"]&.match(regex)
      next if match.blank?

      "#{match[1]},#{match[2]}"
    end
  end

  auto_updates true
  depends_on macos: :monterey

  app "WorkBuddy.app"

  zap trash: [
    "~/.workbuddy",
    "~/Library/Application Support/WorkBuddy",
    "~/Library/Caches/com.workbuddy.workbuddy",
    "~/Library/Caches/com.workbuddy.workbuddy.ShipIt",
    "~/Library/Preferences/com.workbuddy.workbuddy.plist",
    "~/Library/Saved Application State/com.workbuddy.workbuddy.savedState",
  ]
end
