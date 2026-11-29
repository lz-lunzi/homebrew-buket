class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.13.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.1/KiroCrew-0.13.1-arm64-mac.zip"
      sha256 "c42dd33587c33adc0b51e51a768f351b08697ade7ce23724168dfa840051f8d4"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.1/KiroCrew-0.13.1-x64-mac.zip"
      sha256 "12407d28c501b5927d1278958e65a3ff8e0f12f457ab4713e08afeeeeeca5c76"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.1/KiroCrew-0.13.1-arm64.AppImage"
      sha256 "9cace22225f4f5d42b385fe89f5255243c5010ee81ef00da7f4d00adbe81d7a4"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.13.1/KiroCrew-0.13.1-x86_64.AppImage"
      sha256 "2f4ca560ef96f99db76fe610ad16457ac488774b129acabd5589effbab633baf"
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
