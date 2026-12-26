class Cumora < Formula
  desc "AI agent 团队聊天桌面应用（Linux 官方仅 amd64，deb 解包）"
  homepage "https://cumora.ai"
  url "https://github.com/yetone/cumora-releases/releases/download/v0.21.1/cumora_0.21.1_amd64.deb"
  version "0.21.1"
  sha256 "000c9b5bf67ce4df65f6e4d3a3a87f25d002eaefe61018a4bce9362adbd7e93c"
  license "MIT"

  livecheck do
    url "https://github.com/yetone/cumora-releases/releases"
    strategy :github_latest
  end

  depends_on :linux

  # 上游 Linux 只发 amd64 deb/AppImage，无 ARM 包。

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 zerotier-one/vscode）。
    deb = Dir["*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb
    deb = File.expand_path(deb)

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", deb
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      safe_system "tar", "-xJf", data_tar if data_tar.end_with?(".xz")
    end

    # /opt/Cumora（Electron 应用目录）整体进 libexec
    libexec.install pkg/"opt/Cumora"
    bin.install_symlink libexec/"cumora" => "cumora"

    # hicolor 图标保持原尺寸结构，便于桌面环境缩放
    Dir.glob(pkg/"usr/share/icons/hicolor/*/apps/cumora.png").each do |icon|
      size = File.basename(File.dirname(File.dirname(icon)))
      (share/"icons/hicolor/#{size}/apps").install icon
    end

    # 桌面入口重写 Exec/Icon 为 opt_* 稳定软链（deb 自带的绝对路径在 upgrade 后失效）
    (share/"applications").mkpath
    (share/"applications/cumora.desktop").write <<~EOS
      [Desktop Entry]
      Name=Cumora
      Comment=Where agent teams gather
      Exec=#{opt_bin}/cumora %U
      Icon=#{opt_share}/icons/hicolor/512x512/apps/cumora.png
      Type=Application
      StartupWMClass=Cumora
      Categories=Network;
      MimeType=x-scheme-handler/cumora;
    EOS
  end

  def caveats
    <<~EOS
      GUI 启动需系统提供桌面库（deb Depends：libgtk-3、libnss3、libxss1、
      libxtst6、libnotify4、libatspi2.0-0、libsecret-1-0 等），Homebrew 不自动补齐：
        sudo apt-get install libgtk-3-0 libnotify4 libnss3 libxss1 libxtst6 \
          xdg-utils libatspi2.0-0 libuuid1 libsecret-1-0 libappindicator3-1
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/cumora --version")
  end
end
