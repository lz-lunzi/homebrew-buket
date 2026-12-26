cask "alma" do
  version "0.4.3091"

  on_arm do
    sha256 "0d10915007d641da1dde2bed792459cfc184f3b7d4ba2610bd80ac5efa6b4f54"

    url "https://github.com/yetone/alma-releases/releases/download/v#{version}/alma-#{version}-mac-arm64.dmg"
  end
  on_intel do
    sha256 "4c886f5827f29a6fab18d5c26507ca8012affc8b3c4fc15b17ed23f3e8f8e7c0"

    url "https://github.com/yetone/alma-releases/releases/download/v#{version}/alma-#{version}-mac-x64.dmg"
  end

  name "Alma"
  desc "AI agent harness and the GUI client for herdr"
  homepage "https://alma.now"

  livecheck do
    url "https://github.com/yetone/alma-releases/releases"
    strategy :github_latest
  end

  depends_on :macos

  app "Alma.app"
end
