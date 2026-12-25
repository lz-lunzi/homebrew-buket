class Kirocrew < Formula
  desc "Open-source agent harness for autonomous coding crews (by Kiro)"
  homepage "https://kiro.dev/crew/"
  version "0.17.0"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.0/KiroCrew-0.17.0-arm64-mac.zip"
      sha256 "f350c03379501de29f087bd1c6673a6e574afd904e1ee86b8e57f22596b56a02"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.0/KiroCrew-0.17.0-x64-mac.zip"
      sha256 "4caa0de99a51692c88f194d12093e48293fa7daa7aebc2941a567179772e81b4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.0/KiroCrew-0.17.0-arm64.AppImage"
      sha256 "bb984ec0ce929bf7ab3d3705de392a8b9d0fae44335bb9733edf2c262fdf49b7"
    end
    on_intel do
      url "https://github.com/kirodotdev/KiroCrew/releases/download/v0.17.0/KiroCrew-0.17.0-x86_64.AppImage"
      sha256 "9963ac028c635167f2967129a853a6429afbb10349963fd5ce8384e90cccfec0"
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
