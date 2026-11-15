class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.259"
  revision 1
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.259/Orca-1.4.259-arm64-mac.zip"
      sha256 "b0c7431d5540251760922792a763ba11aacdc2086c85c5f507d8e6b7d70e28f8"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.259/Orca-1.4.259-mac.zip"
      sha256 "d7488ff3f7e0805d5d517800058803addf51d855634e25fbfc66eb6cf67fa638"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.259/orca-linux-arm64.AppImage"
      sha256 "ad0e3d2120673912e62e80f1104efd8a8ddfd2015cd910b5a0219ad451205d04"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.259/orca-linux.AppImage"
      sha256 "3e3c6eac69e32e219fa08e2c4a926882862ab107345fddd1c4f196ba7b0a9885"
    end
  end

  def install
    if OS.mac?
      prefix.install Dir["*.app"]
      bin.install_symlink prefix/"Orca.app/Contents/MacOS/Orca" => "orca"
    else
      # AppImages need FUSE at runtime. Instead of extract-and-run (which
      # unpacks the whole ~250MB image to /tmp on EVERY launch), unpack once
      # at install time and exec the upstream AppRun wrapper directly.
      libexec.mkdir
      appimage = Pathname(Dir.glob("orca-linux*.AppImage").first).expand_path
      chmod "+x", appimage
      system appimage, "--appimage-extract"
      libexec.install "squashfs-root" => "orca"

      # AppRun locates APPDIR by walking up from its own path; keep it executable.
      # Paseo 的 AppImage（APPIMAGE_EXTRACT_AND_RUN=1）会把 APPDIR/APPIMAGE/ARGV0
      # 导出到整个 daemon 环境，Agent 终端继承后 AppRun 会误用 Paseo 的解包目录，
      # 报 `orca-ide: 没有那个文件或目录`。头部强制 unset，让 AppRun 只认自己所在目录。
      inreplace libexec/"orca/AppRun",
        'if [ -z "$APPDIR" ] ; then',
        'unset APPDIR APPIMAGE ARGV0 APPIMAGE_EXTRACT_AND_RUN\nif [ -z "$APPDIR" ] ; then'
      chmod 0755, libexec/"orca/AppRun"

      # .desktop + icon for application launchers.
      desktop = libexec/"orca/orca-ide.desktop"
      inreplace desktop, "Exec=AppRun %U", "Exec=#{opt_bin}/orca %U"
      # Icon 主题名在 GNOME 下查不到（linuxbrew share 不在 XDG_DATA_DIRS），
      # 用绝对路径；走 opt_share 稳定软链，brew upgrade 后自动改指向。
      # StartupWMClass 保留上游的 orca：Electron 43 Wayland app_id 取
      # package.json name（orca），改成 orca-ide 会导致 dock 运行窗口与固定条目不合并
      inreplace desktop, "Icon=orca-ide", "Icon=#{opt_share}/icons/hicolor/512x512/apps/orca-ide.png"
      (share/"applications").install desktop
      (share/"icons/hicolor/512x512/apps").install libexec/"orca/usr/share/icons/hicolor/512x512/apps/orca-ide.png"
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
