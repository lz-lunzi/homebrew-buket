class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.10.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.10.0/KiroCrew-0.10.0-arm64-mac.zip"
      sha256 "c4443ac54498dea852c8c6f0a841495a782c100fa7693ff07c5657667301387e"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.10.0/KiroCrew-0.10.0-x64-mac.zip"
      sha256 "f178bed1045a84579ef01d4bb4c169cafd78f53e0559ee132c99546c58aaf7bb"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.10.0/KiroCrew-0.10.0-arm64.AppImage"
      sha256 "d70a177c0e181794001d6947f7cdab0347d0e3b328f524119f09805ce1fc8193"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.10.0/KiroCrew-0.10.0-x86_64.AppImage"
      sha256 "094df999ae787bcb2ee63165d5a4808cfec7c5591c034de914cc011942ef4915"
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
