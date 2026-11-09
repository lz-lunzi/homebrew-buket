cask "muxin" do
  version "0.9.0"
  sha256 "5155a646bf7ea6ce1e7d5e79a7b642f634a97a83b41434521896a18296c38120"

  url "https://github.com/LumaryLabsLLC/muxin/releases/download/v#{version}/Muxin-#{version}-macos.dmg"
  name "Muxin"
  desc "All your machines in one app, for you and your AI agents"
  homepage "https://muxin.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :monterey

  app "Muxin.app"
  binary "#{appdir}/Muxin.app/Contents/MacOS/muxin"
  binary "#{appdir}/Muxin.app/Contents/MacOS/muxin", target: "muxen"

  zap trash: [
    "~/.cache/muxen",
    "~/.config/muxen",
    "~/.config/muxin",
    "~/.muxen",
    "~/Library/Caches/muxen",
    "~/Library/LaunchAgents/com.lumarylabs.muxen-agent.plist",
    "~/Library/Preferences/com.lumarylabs.muxen.plist",
  ]
end
