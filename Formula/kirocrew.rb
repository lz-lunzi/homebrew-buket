class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.14.3"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.3/KiroCrew-0.14.3-arm64-mac.zip"
      sha256 "7b7747eb34b48d8691a6b07640d4a632d6a5192dbd0d407ef2fb8ab450fe9abf"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.3/KiroCrew-0.14.3-x64-mac.zip"
      sha256 "84e08c043ce77273fab9accbe1d29594c7955249459cc7a86668ecc196cd6a15"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.3/KiroCrew-0.14.3-arm64.AppImage"
      sha256 "338610feb5a22b57d499252916b9da3c181874ac381867dafb4979337edf0637"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.14.3/KiroCrew-0.14.3-x86_64.AppImage"
      sha256 "9d32c79aaf9eeda9d0e79d535e6bc2dad71546bcf887aa3ac5488e8914340468"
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
