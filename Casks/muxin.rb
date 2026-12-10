cask "muxin" do
  version "0.20.2"
  sha256 "ba2edf4ea246a70e24967a9347e1b63d5df11199743e5df4ac26673e8a7c2617"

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
