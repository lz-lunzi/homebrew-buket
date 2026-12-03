class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.14.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.1/KiroCrew-0.14.1-arm64-mac.zip"
      sha256 "9def353d37ed91cfb5f685c57cded01038e30caefc3a4d1c2338c143e17ddfe6"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.1/KiroCrew-0.14.1-x64-mac.zip"
      sha256 "c753c39d26632abe9f6919949a5831916126c0d5205fbd13edad2e88483e9fd4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.1/KiroCrew-0.14.1-arm64.AppImage"
      sha256 "c4c62986e010789783edde8250e153791c8d8aea6d4bbfaccdba690d4bd29367"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.1/KiroCrew-0.14.1-x86_64.AppImage"
      sha256 "88300d03fa5efeae38e0bc8eb92c78758c6bb4258d9ebe6895946fcc96b4c21f"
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
