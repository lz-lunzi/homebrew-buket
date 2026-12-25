class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.323"
  revision 1
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.323/Orca-1.4.323-arm64-mac.zip"
      sha256 "b4c7dc9e322607797c68f585946c0469100061d75eec5b110e589fe1728ccbc4"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.323/Orca-1.4.323-mac.zip"
      sha256 "e3a28276dd4927378a6c659c0b17db740a5e278a357ec7eb8014f4318ccd2846"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.323/orca-linux-arm64.AppImage"
      sha256 "2d091dd62d80e38e10a442d1fec17e151ad17a12a02c89ce884efea6466e3149"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.323/orca-linux.AppImage"
      sha256 "2ad03fb0137920cd1c182d7a37035809e7b8b12c13ff42b5d672f2f39d3f9563"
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
        %Q{unset APPDIR APPIMAGE ARGV0 APPIMAGE_EXTRACT_AND_RUN\nif [ -z "$APPDIR" ] ; then}
      # 上游在报错检查前还有第二次 unset，会把上面推导出的 APPDIR 清掉，
      # 导致 "could not locate the AppDir"。删掉报错块前的那次 unset。
      inreplace libexec/"orca/AppRun",
        %Q{unset APPDIR APPIMAGE ARGV0 APPIMAGE_EXTRACT_AND_RUN\nif [ -z "$APPDIR" ] ; then\n  echo "ERROR},
        %Q{if [ -z "$APPDIR" ] ; then\n  echo "ERROR}
      chmod 0755, libexec/"orca/AppRun"
      bin.install_symlink libexec/"orca/AppRun" => "orca"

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
