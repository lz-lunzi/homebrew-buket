class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.9.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v#{version}/KiroCrew-#{version}-arm64-mac.zip"
      sha256 :no_check
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v#{version}/KiroCrew-#{version}-x64-mac.zip"
      sha256 :no_check
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v#{version}/KiroCrew-#{version}-arm64.AppImage"
      sha256 :no_check
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v#{version}/KiroCrew-#{version}-x86_64.AppImage"
      sha256 :no_check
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
