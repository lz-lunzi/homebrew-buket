cask "flclash" do
  version "0.9.4"

  on_arm do
    sha256 "db0784e7e5a69fc93da85accf4d8d80812e7e014f2082609da395ba6124195c5"

    url "https://github.com/chen08209/FlClash/releases/download/v#{version}/FlClash-#{version}-macos-arm64.dmg"
  end
  on_intel do
    sha256 "481f742112572a6488a5ec40ddd071283dc59eb4d91da1e399be25acaf79e8eb"

    url "https://github.com/chen08209/FlClash/releases/download/v#{version}/FlClash-#{version}-macos-amd64.dmg"
  end

  name "FlClash"
  desc "Multi-platform proxy client based on ClashMeta"
  homepage "https://github.com/chen08209/FlClash"

  livecheck do
    url "https://github.com/chen08209/FlClash/releases"
    strategy :github_latest
  end

  depends_on :macos

  app "FlClash.app"

  caveats <<~EOS
    FlClash is a multi-platform proxy client based on ClashMeta.

    Features:
    - Multi-platform: Android, Windows, macOS and Linux
    - Adaptive multiple screen sizes, Multiple color themes available
    - Based on Material You Design, Surfboard-like UI
    - Supports data sync via WebDAV
    - Support subscription link, Dark mode
  EOS
end
