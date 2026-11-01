class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.11.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.1/KiroCrew-0.11.1-arm64-mac.zip"
      sha256 "eb573384b181d3eedf844321c70cac5b892953848b2df126ebcbc05bbe88cb1d"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.1/KiroCrew-0.11.1-x64-mac.zip"
      sha256 "0d46c4a8fa5cbbb1caaefb7b903607aa3a749aa0b79981bf3bc62152014ee86a"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.1/KiroCrew-0.11.1-arm64.AppImage"
      sha256 "91bc558eb701d4c9bed2442cee7a564d0b3de488c0a8115c07feb3d81e519138"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.11.1/KiroCrew-0.11.1-x86_64.AppImage"
      sha256 "c519225e8a37d75f904cc127060a437cb0bec59b5d2e35e5551e4ada5f9d146f"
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
