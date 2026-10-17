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
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.9.0/KiroCrew-0.9.0-arm64-mac.zip"
      sha256 "35fbe884b7b53d6a28fb9e980634c7030e3db1c9e325c9190627f182380e6afd"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.9.0/KiroCrew-0.9.0-x64-mac.zip"
      sha256 "1318dc792d8613f8efffda0d05d3c140a49dad0378daaa3a3b3d0a0d8c655a61"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.9.0/KiroCrew-0.9.0-arm64.AppImage"
      sha256 "e3f844ddb4e0c8f1c78084764e80f33be2e3be46dfd51036cbbd00d900f45106"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.9.0/KiroCrew-0.9.0-x86_64.AppImage"
      sha256 "78ed3cf76d26bbe64b06511e0b9f02623dcefee6a9df27bf2020a6f9b2a56a4d"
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
