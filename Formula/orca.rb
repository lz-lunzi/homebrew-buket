class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.239"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.239/Orca-1.4.239-arm64-mac.zip"
      sha256 "08e92150f2fb375b2b65d35fcb6f361da2e4f3e522b2051ab2621e712fdec908"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.239/Orca-1.4.239-mac.zip"
      sha256 "7962c8a6efbef79d26b0a8b1f03065b8e86156cc2a7ac0ae8ca9b19d0a01fec4"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.239/orca-linux-arm64.AppImage"
      sha256 "f2ab231fef022a1be4bd77ff9da5647092fefcda9453f10a2050fbe5029305df"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.239/orca-linux.AppImage"
      sha256 "9c10b548b530e08fc123a46746aa3bfa66e15e349fa9014a75a2addc5c4f26cd"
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
      inreplace desktop, "Exec=AppRun %U", "Exec=#{opt_bin}/orca %U"
      # Icon 主题名在 GNOME 下查不到（linuxbrew share 不在 XDG_DATA_DIRS），
      # 用绝对路径；走 opt_share 稳定软链，brew upgrade 后自动改指向。
      # StartupWMClass 保留上游的 orca：Electron 43 Wayland app_id 取
      # package.json name（orca），改成 orca-ide 会导致 dock 运行窗口与固定条目不合并
      inreplace desktop, "Icon=orca-ide", "Icon=#{opt_share}/icons/hicolor/512x512/apps/orca-ide.png"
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
