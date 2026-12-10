cask "cindy" do
  arch arm: "arm64", intel: "x64"

  version "0.1.170"
  sha256 arm:   "33eae0a7caffe90cff1895e7a35ee91768c944c77585cb90f4bcdbaa2b05fff9",
         intel: "3a3d17701691a52a57262c148cf5e08343990af344b641713a935a8cf31eb484"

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
