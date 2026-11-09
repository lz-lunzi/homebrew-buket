cask "github-store" do
  version "1.9.4"

  on_arm do
    sha256 "637629d4e3d6dcf3220e16006e9a162eb2bf784932b04a6cb193caea450b255e"
    url "https://github.com/komi-store/komi-store/releases/download/v#{version}/Komi-Store-#{version}-arm64.dmg"
  end
  on_intel do
    sha256 "a0b35ffd7f806917b3e7786a83bb4953807601d76a3f173a254f950de9d99735"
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
