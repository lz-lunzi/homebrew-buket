class Paseo < Formula
  desc "Orchestrate multiple coding agents from desktop and mobile"
  homepage "https://paseo.sh/"
  url "https://github.com/getpaseo/paseo/releases/download/v#{version}/Paseo-x86_64.AppImage"
  version "0.11.4"

  sha256 "0af093805537d411e54fee8c39fae40aaeca3158c35c0df7280ae71425128871"
  livecheck do
    url :stable
    strategy :github_latest
  end

  # macOS 走官方 homebrew/cask/paseo（dmg），本 formula 只管 Linux
  depends_on arch: :x86_64
  depends_on :linux

  def install
    # AppImages need FUSE at runtime; extract-and-run works everywhere
    # (CI containers, systems without libfuse) at a small startup cost.
    appimage = Dir["*Paseo-x86_64.AppImage"].first || Dir["*.AppImage"].first
    odie "未找到 Paseo AppImage" unless appimage
    libexec.install appimage => "paseo.AppImage"
    chmod 0755, libexec/"paseo.AppImage"
    (bin/"paseo").write_env_script libexec/"paseo.AppImage",
                                   APPIMAGE_EXTRACT_AND_RUN: "1",
                                   TMPDIR:                   "#{HOMEBREW_PREFIX}/var/tmp"

    # 桌面入口 + 图标：unsquashfs 直接解，不依赖 AppImage runtime/FUSE
    # ponytail: 假设系统有 unsquashfs（squashfs-tools）；没有时跳过 desktop/icon，仅命令行可用
    # brew 构建环境 PATH 受限，用绝对路径找 unsquashfs
    unsquashfs = ["/usr/bin/unsquashfs", "/bin/unsquashfs", "/usr/local/bin/unsquashfs"].find do |p|
      File.executable?(p)
    end
    if unsquashfs
      # AppImage = runtime 前缀 + squashfs，定位偏移后直接解
      offset = `#{libexec}/paseo.AppImage --appimage-offset`.to_i
      mkdir_p "squashfs-root"
      system unsquashfs, "-o", offset.to_s, "-d", "squashfs-root", libexec/"paseo.AppImage"
      extracted = Pathname("squashfs-root")

      desktop = extracted/"Paseo.desktop"
      if desktop.exist?
        (share/"applications").install desktop => "paseo.desktop"
        inreplace share/"applications/paseo.desktop",
                  /^Exec=.*/, "Exec=#{opt_bin}/paseo %U"
        inreplace share/"applications/paseo.desktop",
                  /^Icon=.*/, "Icon=#{opt_share}/icons/hicolor/128x128/apps/paseo.png"
      end

      icon = extracted/"usr/share/icons/hicolor/128x128/apps/Paseo.png"
      icon = extracted/"Paseo.png" unless icon.exist?
      (share/"icons/hicolor/128x128/apps").install icon => "paseo.png"
    end
  end

  # 刷新桌面数据库，让启动器立刻看到新 entry
  post_install_steps do
    if_path_exists "/usr/bin/update-desktop-database", base: :absolute do
      run "/usr/bin/update-desktop-database",
          args:           ["{{HOMEBREW_PREFIX}}/share/applications"],
          base:           :absolute,
          must_succeed:   false,
          writable_paths: ["share/applications"],
          writable_base:  :homebrew_prefix
    end
  end

  def caveats
    <<~EOS
      Start the app:
        paseo

      Desktop entry and icon are installed automatically.
      macOS users: use the official cask instead (`brew install --cask paseo`).
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/paseo --version")
  end
end
