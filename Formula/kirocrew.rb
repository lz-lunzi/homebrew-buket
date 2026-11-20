class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.13.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.0/KiroCrew-0.13.0-arm64-mac.zip"
      sha256 "715e5d41cbd8238ba87efb4ee27d8267c5b5541250860d12582c7943580a3ca9"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.0/KiroCrew-0.13.0-x64-mac.zip"
      sha256 "3312053a308653daba0be7d3554214debd6cac2811e162e34f262add6ffaa49a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.0/KiroCrew-0.13.0-arm64.AppImage"
      sha256 "68aa6b12ddf9f2aa6e2f19781db329ba298bf7a2653fd8fef04521bd27679ab1"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.0/KiroCrew-0.13.0-x86_64.AppImage"
      sha256 "37cf84928ba58be868f55cb381bb95b7e650aeba6b33a10d37cc39751ee658bd"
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
