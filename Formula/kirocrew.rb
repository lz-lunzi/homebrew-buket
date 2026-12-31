class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.18.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.18.0/KiroCrew-0.18.0-arm64-mac.zip"
      sha256 "3379dccdd20fcc56d02ac79098f75d7a9a370c711ff4b321bd6691bf43f28a77"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.18.0/KiroCrew-0.18.0-x64-mac.zip"
      sha256 "d4667e9bb393b20eac234e8bf0ca20cff051b4ab1ee2a79345487cf7c18011fc"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.18.0/KiroCrew-0.18.0-arm64.AppImage"
      sha256 "255a8efff7d1f4577417dffab573819a75576011ee9c960379d1e220639ff0c8"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.18.0/KiroCrew-0.18.0-x86_64.AppImage"
      sha256 "8b35f268e9f13505d4abc1752b732714bc88cd639d169fe3878ba5810c934413"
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
