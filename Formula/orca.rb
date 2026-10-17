class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.224"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.224/Orca-1.4.224-arm64-mac.zip"
      sha256 "dedaaf3d5022a406271c0d09a4bea5da3b17c2edf60e919c7e4ab1283ad7a814"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.224/Orca-1.4.224-mac.zip"
      sha256 "1797b960562976a43ad943ddda4e3dace13db31b4d18874d760d87476ce13d0c"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.224/orca-linux-arm64.AppImage"
      sha256 "287c34e64bda1348cd46445194bd06d0e0ea6f35d775f7405c0a61147147b34d"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.224/orca-linux.AppImage"
      sha256 "b1fe9102d987d35d97eb6d9c274a93d9e951aadbe864fc2251a315023f60c746"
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
