class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.14.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.0/KiroCrew-0.14.0-arm64-mac.zip"
      sha256 "489c1defb53e76fd3bde7ec51e2c4eaebd88f8f0eb6459cf04796368b3e6f63e"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.0/KiroCrew-0.14.0-x64-mac.zip"
      sha256 "0a0d661db315328d48423fed3dd32fbe6303fa92ee31e3a0acd1d8656bb02846"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.0/KiroCrew-0.14.0-arm64.AppImage"
      sha256 "b415215319ff55f8b55bd1e4f7036352e40cab1adb016ec297650b83dbb3a4f0"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.0/KiroCrew-0.14.0-x86_64.AppImage"
      sha256 "98f762cec6b27d1c036921c9f1696251a9400d8e664b36027ae064ef62e079f4"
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
