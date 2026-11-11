cask "muxin" do
  version "0.15.0"
  sha256 "dc45c1238c88e3a0341337af927e490b97cf19fdd8b30e00a9762b4d6d32a343"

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
