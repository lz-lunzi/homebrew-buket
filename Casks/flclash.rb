cask "flclash" do
  version "0.8.99"

  on_arm do
    sha256 "88ae59399ca97b9f682b7b93d7a5c8e9edb8b95fa84cd73b98f21a26bf4de851"

    url "https://github.com/chen08209/FlClash/releases/download/v#{version}/FlClash-#{version}-macos-arm64.dmg"
  end
  on_intel do
    sha256 "9752ebf25fc3d093b9b9abf637366cf60e90b7e8348172a631237c92ffac6879"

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
