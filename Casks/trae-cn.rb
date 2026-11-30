cask "trae-cn" do
  arch arm: "arm64", intel: "x64"

  version "2.3.90452"
  sha256 arm:   "e010d62256fa82c1ba0739c056344c92bca5591d0f0686a6bc5a1f7306a01803",
         intel: "7001afbfaf3259d41c9206064a5e5718441ccef708006798c1c75e746547848c"

  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/pkg/app/releases/stable/#{version}/darwin/TRAE_CN-darwin-#{arch}.dmg"
  name "Trae CN"
  desc "AI IDE and work platform by ByteDance (Chinese version, Trae Work + Trae Code merged)"
  homepage "https://www.trae.cn/"

  livecheck do
    url "https://api.trae.cn/icube/api/v1/native/version/trae/cn/latest"
    strategy :json do |json|
      json.dig("data", "manifest", "darwin", "download")
          &.find { |d| d["region"] == "cn" }&.dig("apple")
          &.[](%r{stable/(\d+(?:\.\d+)*)/}, 1)
    end
  end

  deprecate! date: "2026-10-10", because: "moved to homebrew/cask", replacement_cask: "trae-cn"
  disable! date: "2027-10-10", because: "moved to homebrew/cask", replacement_cask: "trae-cn"

  auto_updates true
  depends_on macos: :monterey

  app "Trae CN.app"

  zap trash: [
    "~/Library/Application Support/cn.trae.app",
    "~/Library/Caches/cn.trae.app",
    "~/Library/Preferences/cn.trae.app.plist",
    "~/Library/Saved Application State/cn.trae.app.savedState",
  ]
end
