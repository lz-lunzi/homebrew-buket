cask "flclash" do
  version "0.9.3"

  on_arm do
    sha256 "980e9cc3bd47d2090876e5e3c06f774e32a89330d83aa66ac3f8490e39924d9b"

    url "https://github.com/chen08209/FlClash/releases/download/v#{version}/FlClash-#{version}-macos-arm64.dmg"
  end
  on_intel do
    sha256 "9738eebec4c8dd017bebb608f2d1e8c209cf5aa97cc4f181783036b66dd3c944"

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
