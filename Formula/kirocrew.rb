class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.15.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.15.0/KiroCrew-0.15.0-arm64-mac.zip"
      sha256 "3a5f443a651fd29f5ef67711a757c36c4d83c57cdec6127456f452b868e35fa0"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.15.0/KiroCrew-0.15.0-x64-mac.zip"
      sha256 "dc31718193ce3f3d4cce6870f87922320ac475fa662abd444a8ff36c19ae386f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.15.0/KiroCrew-0.15.0-arm64.AppImage"
      sha256 "7e21d73ca4af637d88a156e8fbc239e86ec5ecc36d8ca5d71c6b14ea5b01ca91"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.15.0/KiroCrew-0.15.0-x86_64.AppImage"
      sha256 "bde17a1fe2393957dce577d801ee3111b56f4320b72a3dc249db7550d960734e"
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
