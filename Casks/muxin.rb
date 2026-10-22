cask "muxin" do
  version "0.6.0"
  sha256 "318235ccd00038b1f2dac5d1a834432d77e79c7fadc8bb81418b7766b71cc950"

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
