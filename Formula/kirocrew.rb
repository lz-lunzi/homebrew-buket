class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.12.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.0/KiroCrew-0.12.0-arm64-mac.zip"
      sha256 "1ed76df80753942fc0af21dec9e2268c05280131b686146fb5051732b161e7fd"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.0/KiroCrew-0.12.0-x64-mac.zip"
      sha256 "65754a9152d2dfa879ccfee6c46335d3be9bfc02d9969311189769ad7c5c3941"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.0/KiroCrew-0.12.0-arm64.AppImage"
      sha256 "faafa05f17e85c9caaa38388670b4a7c4be5462ee47251acb90941272670eeec"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.0/KiroCrew-0.12.0-x86_64.AppImage"
      sha256 "b068438090062804cd0e14e9339c0ba46e419af63c72b8da8810299eb8a474a2"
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
