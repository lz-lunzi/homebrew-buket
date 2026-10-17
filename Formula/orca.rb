class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.229"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.229/Orca-1.4.229-arm64-mac.zip"
      sha256 "e76f874ba341aadb706b5add7e9a4fce01e17d750675e903bb33b6c202bae627"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.229/Orca-1.4.229-mac.zip"
      sha256 "c186c7d7fe15fe9eeadd616b67dd16800c3b3d8409ce5cfd0fb1d464aa445528"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.229/orca-linux-arm64.AppImage"
      sha256 "701419ea1a335baf6d15b9ac62ae94f6826ce56376d082e9b190dacbe84fe21e"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.229/orca-linux.AppImage"
      sha256 "033e947e59ddf4f66b751888257dd798f88346db730af186fec94a6e551d7da0"
    end
  end

  def install
    if OS.mac?
      prefix.install Dir["*.app"]
      bin.install_symlink prefix/"Orca.app/Contents/MacOS/Orca" => "orca"
    else
      # AppImages need FUSE at runtime; extract-and-run works everywhere
      # (CI containers, systems without libfuse) at a small startup cost.
      libexec.install Dir.glob("orca-linux*.AppImage").first => "orca.AppImage"
      (bin/"orca").write_env_script libexec/"orca.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"

      # Extract .desktop and icons so the app shows up in application launchers
      # ponytail: extract at build time; if upstream ships .desktop alongside
      # AppImage assets, install directly instead
      ENV["APPIMAGE_EXTRACT_AND_RUN"] = "1"
      chmod "+x", libexec/"orca.AppImage"
      system libexec/"orca.AppImage", "--appimage-extract", "orca-ide.desktop"
      desktop = Pathname(Dir.pwd)/"squashfs-root/orca-ide.desktop"
      inreplace desktop, "Exec=AppRun %U", "Exec=#{bin}/orca %U"
      (share/"applications").install desktop
      rm_r "squashfs-root"

      system libexec/"orca.AppImage", "--appimage-extract", "usr/share/icons/hicolor/512x512/apps/orca-ide.png"
      (share/"icons/hicolor/512x512/apps").install "squashfs-root/usr/share/icons/hicolor/512x512/apps/orca-ide.png"
      rm_r "squashfs-root"
    end
  end

  def caveats
    <<~EOS
      Orca — IDE for orchestrating AI coding agents.

      Start the app:
        orca

      For headless / server use:
        orca serve

      Visit https://onorca.dev/ for documentation.
    EOS
  end

  test do
    assert_match "orca", shell_output("#{bin}/orca --version")
  end
end
