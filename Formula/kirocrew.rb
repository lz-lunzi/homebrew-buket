class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.12.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.1/KiroCrew-0.12.1-arm64-mac.zip"
      sha256 "4a522d604d175b863d4992ae9f90ae71812ada0080090b10865e1623ef8fda2c"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.1/KiroCrew-0.12.1-x64-mac.zip"
      sha256 "2f46b6733b7a21520e175f5a338e9483bbf82f0d19fe6dffd2fd3bd7d2840e4b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.1/KiroCrew-0.12.1-arm64.AppImage"
      sha256 "c552c8006f016759ce5bb39ef701146bdd6a031c7cc0ea8f93d6a331d270f00a"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.1/KiroCrew-0.12.1-x86_64.AppImage"
      sha256 "f64fdcf81f3ad1f83762daaa68b3d0dfce839a34960e7fa43db35bee154bab12"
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
