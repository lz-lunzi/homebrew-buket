cask "openagents" do
  arch arm: "arm64", intel: "x64"

  version "1.1.18"
  sha256 arm:   "79fc65db4d6321ae1670dc2fac24de678fb9cd7a0dc0da24c0fa00cd3e1dfcf0",
         intel: "5b0b44b9a6a8f056d7dae7bf1ce6d35a12c5cb81a02b715a4ef622f9a830a682"

  # 上游 release：https://github.com/openagents-org/openagents/releases/tag/launcher-v1.1.12
  url "https://github.com/openagents-org/openagents/releases/download/launcher-v#{version}/OpenAgents-#{version}-mac-#{arch}.dmg"
  name "OpenAgents"
  desc "Desktop launcher for connecting local AI agents to a shared workspace"
  homepage "https://openagents.org/"

  livecheck do
    url :url
    strategy :github_latest
    regex(/launcher-v(\d+(?:\.\d+)+)/i)
  end

  # electron-updater 走 https://dl.openagents.org/launcher/stable 就地替换
  # /Applications/OpenAgents.app，brew 不与之竞争（--greedy 才强制升级）。
  auto_updates true

  # macOS-only dmg（无 Linux 构建）；显式声明避免 Linux 侧 readall 报缺失 Linux stanzas。
  depends_on :macos

  app "OpenAgents.app"

  # 应用调用 app.setName("OpenAgents")，故 userData 为
  # ~/Library/Application Support/OpenAgents；旧版曾叫 "OpenAgents Launcher"。
  # CLI / agent runtime 数据统一落在 ~/.openagents。
  zap trash: [
    "~/.openagents",
    "~/Library/Application Support/OpenAgents",
    "~/Library/Application Support/OpenAgents Launcher",
    "~/Library/Caches/com.openagents.launcher",
    "~/Library/Caches/com.openagents.launcher.ShipIt",
    "~/Library/HTTPStorages/com.openagents.launcher",
    "~/Library/Preferences/com.openagents.launcher.plist",
    "~/Library/Saved Application State/com.openagents.launcher.savedState",
  ]
end
