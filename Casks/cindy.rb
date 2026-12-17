cask "cindy" do
  arch arm: "arm64", intel: "x64"

  version "0.1.190"
  sha256 arm:   "dfdf85688c50b09c7759b35915381503047291d36bb39ac8932d6ea25f035886",
         intel: "66aa51e353f257081e68003218b182f466d72f6151d9186ed48380fc4c59a743"

  url "https://github.com/makecindy/cindy/releases/download/v#{version}/cindy-#{version}-darwin-#{arch}-cn.dmg"
  name "Cindy"
  desc "Open-source AI agent linking devices, tasks, files and models (China build)"
  homepage "https://cindy.cn/"

  livecheck do
    url :url
    strategy :github_latest
  end

  # 上游自带 cindy-updater + hotfix CDN，应用会就地自更新；与 Orca 同理交给
  # 应用自己升，brew 不与之竞争（除非显式 --greedy）。
  auto_updates true
  depends_on macos: :ventura

  app "Cindy.app"

  # cn 构建沿用 Electron 默认 userData 目录 Cindy（上游 regionUserData.ts），
  # 其余缓存/偏好按 bundle id com.xd.cindycn 落盘。
  zap trash: [
    "~/Library/Application Support/Cindy",
    "~/Library/Caches/com.xd.cindycn",
    "~/Library/HTTPStorages/com.xd.cindycn",
    "~/Library/Preferences/com.xd.cindycn.plist",
    "~/Library/Saved Application State/com.xd.cindycn.savedState",
    "~/Library/Logs/Cindy",
  ]
end
