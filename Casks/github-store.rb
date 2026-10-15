cask "github-store" do
  version "1.9.2"

  on_arm do
    sha256 "df371a7c4c821125810dacaab04a7fb0bcd40162bc996b798caf21c586fd0f0f"
    url "https://github.com/komi-store/komi-store/releases/download/v#{version}/Komi-Store-#{version}-arm64.dmg"
  end
  on_intel do
    sha256 "2d95aa11a273528978cb2dad427e592d0705bb8e67c099a91a3216677abc4315"
    url "https://github.com/komi-store/komi-store/releases/download/v#{version}/Komi-Store-#{version}-x64.dmg"
  end

  name "Komi Store"
  desc "Free, open-source app store for GitHub releases with one-click installation"
  homepage "https://github.com/komi-store/komi-store"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on :macos

  app "Komi-Store.app"

  caveats <<~EOS
    Komi Store is a cross-platform app store for GitHub releases that provides:
    - Smart discovery of trending, recently updated, and new projects
    - One-click installation from latest GitHub releases
    - Automatic platform detection (APK, EXE, DMG, AppImage, DEB, RPM)
    - Update tracking for installed apps
    - Rich repository details with rendered README content

    Note: macOS may show a warning that Apple cannot verify Komi Store.
    Allow it via System Settings → Privacy & Security → Open Anyway.

    Formerly "GitHub Store". See https://github.com/komi-store/komi-store for more information.
  EOS
end
