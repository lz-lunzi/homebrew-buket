cask "cindy" do
  arch arm: "arm64", intel: "x64"

  version "0.1.184"
  sha256 arm:   "eca61d82b1af7ca21807a04a8b080b312a1155839521fdafb6dc3e561ed48694",
         intel: "39d4569a38befb0b11bebb02e39bcd92891ef90c0adb151377fe9fae9f0ee70a"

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
