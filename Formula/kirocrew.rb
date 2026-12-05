class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.14.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.2/KiroCrew-0.14.2-arm64-mac.zip"
      sha256 "dc05cac479085822e9dca43724f603429738afb3bf04d3c8661483d8dad92b0f"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.2/KiroCrew-0.14.2-x64-mac.zip"
      sha256 "4981ca79bf7f4be31a71634c9b6b784e7f559ffebf35a58b148ea37f83c4b300"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.2/KiroCrew-0.14.2-arm64.AppImage"
      sha256 "8fdfa37c6071a97071c8b4d96fce9c00b14401499d4ab541231ac46ceee3f271"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.2/KiroCrew-0.14.2-x86_64.AppImage"
      sha256 "8dbd0463814990db7c9ac963e4e4d425dd0b8e9e283218933d2801c12ccafd95"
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
