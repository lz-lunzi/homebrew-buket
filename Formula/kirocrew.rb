class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.16.1"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.1/KiroCrew-0.16.1-arm64-mac.zip"
      sha256 "2757c4fe5ebbcd9a4ccce6be13d426974f467e50fe37157f9017c028258e15a8"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.1/KiroCrew-0.16.1-x64-mac.zip"
      sha256 "ea2f3460d178f4a93eba9b4defec238c31d3f0823a1e67fe1550cd97ea9b935c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.1/KiroCrew-0.16.1-arm64.AppImage"
      sha256 "b827451e5418d4ac7247336f68a9777b9cef04089c0f2b28b1d903032e5c1cc5"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.16.1/KiroCrew-0.16.1-x86_64.AppImage"
      sha256 "be6bea5b31ade7547a6953a30745cfbc018aca865e8b5f16ed71f67a5e0f5be5"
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
