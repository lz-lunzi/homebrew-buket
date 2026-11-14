class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.12.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.2/KiroCrew-0.12.2-arm64-mac.zip"
      sha256 "e15a6b71901848651bfc1e7e1458fb83eea4611b2092d67f88116e66afab8d64"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.2/KiroCrew-0.12.2-x64-mac.zip"
      sha256 "bfbcce92b6a18d348d843ad5f80408c837c4f44ddf506b673d015fa0fd62e01d"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.2/KiroCrew-0.12.2-arm64.AppImage"
      sha256 "c2b67ef78115d363a76eb510d0e827cf07c902067cf34cf351b159279c74fdbd"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.12.2/KiroCrew-0.12.2-x86_64.AppImage"
      sha256 "10fc90f0d0b23a71295d5af2bcb83646ab89954791a4980e1fc3f520276b4b7f"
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
