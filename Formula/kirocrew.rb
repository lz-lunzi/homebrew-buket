class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.17.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.1/KiroCrew-0.17.1-arm64-mac.zip"
      sha256 "baa43079bee61828c075f3e5fb59069b5c3305ed9fd08ada248eeda4e3f5e2b3"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.1/KiroCrew-0.17.1-x64-mac.zip"
      sha256 "34b0b039d4996acd710f5b431874579eae01d247d48d92314a7f128489773a86"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.1/KiroCrew-0.17.1-arm64.AppImage"
      sha256 "e68b9f929a936c738da2595f46c6e9e289036898ebad49f039ea74724467fb3f"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.1/KiroCrew-0.17.1-x86_64.AppImage"
      sha256 "53b985a7fa23a58d386350f02a9c5f6fb8eb8be7d0a7d0939843067df940bf89"
    end
  end

  def install
    if OS.mac?
      prefix.install Dir["*.app"]
      binary = Dir[prefix/"Kiro Crew.app/Contents/MacOS/*"].find { |f| File.executable?(f) }
      odie "Kiro Crew binary not found" unless binary
      bin.install_symlink binary => "kirocrew"
    else
      # AppImages need FUSE at runtime; extract-and-run works everywhere
      # (CI containers, systems without libfuse) at a small startup cost.
      appimage = Dir["*.AppImage"].first
      odie "AppImage not found" unless appimage
      libexec.install appimage => "kirocrew.AppImage"
      (bin/"kirocrew").write_env_script libexec/"kirocrew.AppImage",
                                        APPIMAGE_EXTRACT_AND_RUN: "1"
    end
  end

  def caveats
    <<~EOS
      Kiro Crew — open-source agent harness for autonomous coding crews.

      Start the app:
        kirocrew

      Installable skills, sessions, schedules, and issue radar are managed
      in-app. Docs: https://kiro.dev/crew/
    EOS
  end

  test do
    assert_path_exists libexec/"kirocrew.AppImage" if OS.linux?
  end
end
