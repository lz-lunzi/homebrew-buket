cask "cumora" do
  version "0.21.1"

  on_arm do
    sha256 "95f94e14440183aa99c99fe4bd15e0f20c94a7b8ccf441cd3852516015a586d4"

    url "https://github.com/yetone/cumora-releases/releases/download/v#{version}/Cumora-#{version}-arm64.dmg"
  end
  on_intel do
    sha256 "fbcb6958e81e09d4b63215937a91d32d506b418af220451098d003fc9abc3d4a"

    url "https://github.com/yetone/cumora-releases/releases/download/v#{version}/Cumora-#{version}.dmg"
  end

  name "Cumora"
  desc "Cross-platform team chat where AI agents are first-class teammates"
  homepage "https://cumora.ai"

  livecheck do
    url "https://github.com/yetone/cumora-releases/releases"
    strategy :github_latest
  end

  depends_on :macos

  app "Cumora.app"
end
