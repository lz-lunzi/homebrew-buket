class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.16.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.0/KiroCrew-0.16.0-arm64-mac.zip"
      sha256 "0ea7c7fbb771604e863dcccca9d1bef69bfc1812098ee29564e73c9d062375b2"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.0/KiroCrew-0.16.0-x64-mac.zip"
      sha256 "676c425d373992b628a72bd69fc35fd28a1b686eb754c00dd33218766014bd4b"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.0/KiroCrew-0.16.0-arm64.AppImage"
      sha256 "223db7308adecc209899d8fbf4ef526a93225d55d452f52d7090d3be3d4143e9"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.0/KiroCrew-0.16.0-x86_64.AppImage"
      sha256 "6551948dcfccabff7a63268c99da42867610e835fc86e826ae11b229f670b769"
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
