class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.11.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.2/KiroCrew-0.11.2-arm64-mac.zip"
      sha256 "430e28bdd9d0cb38d52f2b5b0ed599aa581a0f24314c456f38a6fab070d79e86"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.2/KiroCrew-0.11.2-x64-mac.zip"
      sha256 "8d863e64b04f639621ed5a08c19a2f9f5b4747db7ee23f13fc08a66455c71878"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.2/KiroCrew-0.11.2-arm64.AppImage"
      sha256 "d212439aff14f68a49e16f0edd02d47ee653981fd10be92d28f26bd28f58f26b"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.2/KiroCrew-0.11.2-x86_64.AppImage"
      sha256 "22c80cc2e654f9d055c2693fcbe2d6f5a6117a098878500d5b10b2d28584d5c6"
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
