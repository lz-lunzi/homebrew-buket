class Orca < Formula
  desc "IDE for orchestrating AI coding agents across terminals and worktrees"
  homepage "https://onorca.dev/"
  version "1.4.311"
  revision 1
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.311/Orca-1.4.311-arm64-mac.zip"
      sha256 "758cb0071a052688f8fd19fa02a633d219e7b418e0f6d75af34fa9acd6c9cfaf"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.311/Orca-1.4.311-mac.zip"
      sha256 "02256c347135b3c4386763f53e509ec492f829fe96fad72c3afdc5ed7066822f"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/stablyai/orca/releases/download/v1.4.311/orca-linux-arm64.AppImage"
      sha256 "076ce6189dceb9f9d128705c433e29c740667f8cc057b38eb16d3af408dd0222"
    end
    on_intel do
      url "https://github.com/stablyai/orca/releases/download/v1.4.311/orca-linux.AppImage"
      sha256 "2d9807218dd7d0b3815bf72c8fdfe0a4820ddf0c73320f0b972e406e1f2089dc"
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
