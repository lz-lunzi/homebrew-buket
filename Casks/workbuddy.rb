cask "workbuddy" do
  arch arm: "arm64", intel: "x64"

  version "5.13.1.46203104,61cd03a9"
  sha256 arm:   "224ab92793c6a6becf42a673fa67c83de028ef496291f258fecdd8c6f230fcea",
         intel: "ec58919ea30bf0ecb9517dc06ce2bcb83f34fa9f1a9ff3a5390f2771220580ec"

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
