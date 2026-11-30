class ClashVergeRev < Formula
  desc "Clash Meta GUI based on Tauri"
  homepage "https://github.com/clash-verge-rev/clash-verge-rev"
  url "https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v2.5.8/Clash.Verge_2.5.8_amd64.deb"
  version "2.5.10"
  sha256 "ceeb7578c6f030b33ddf6346486db24013cf4557cc340de5f312f98a924a8546"
  license "GPL-3.0-only"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  # 官方 Linux 仅提供 deb/rpm；顶层给 amd64，ARM 在 on_linux/on_arm 中覆盖。
  on_linux do
    on_arm do
      url "https://github.com/clash-verge-rev/clash-verge-rev/releases/download/v2.5.10/Clash.Verge_2.5.10_arm64.deb"
      sha256 "729c3bdc84207984fd894cc0ff14e6451fc9335060b5c7efbe378a9f4dbdf8fd"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 vscode）。
    deb = Dir["*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb
    deb = File.expand_path(deb)

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", deb
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      safe_system "tar", "-xzf", data_tar if data_tar.end_with?(".gz")
      safe_system "tar", "-xJf", data_tar if data_tar.end_with?(".xz")
    end

    bin.install Dir[pkg/"usr/bin/*"]

    # Tauri 以「可执行文件所在 bin 的上一级 /lib/<productName>/resources」解析资源；
    # 装到 lib/"Clash Verge" 后，无论 exe 走 keg 还是 prefix 软链都能命中。
    (lib/"Clash Verge").install Dir[pkg/"usr/lib/Clash Verge/resources/*"]

    Dir[pkg/"usr/share/icons/hicolor/*/apps/*.png"].each do |icon|
      size = icon.dirname.basename.to_s
      (share/"icons/hicolor"/size/"apps").install icon
    end

    desktop = pkg/"usr/share/applications/Clash Verge.desktop"
    if desktop.exist?
      (share/"applications").install desktop
      inreplace share/"applications/Clash Verge.desktop",
                "Exec=clash-verge", "Exec=#{opt_bin}/clash-verge"
    end
  end

  def caveats
    <<~EOS
      Clash Verge Rev 是 Tauri 桌面应用，需系统提供 GTK / WebKit 运行库
      （如 libgtk-3、libwebkit2gtk-4.1、libayatana-appindicator3）。

      启动图形界面：
        clash-verge

      若需要 TUN / 系统代理等提权能力，官方提供服务安装脚本（需要 sudo）：
        sudo #{bin}/clash-verge-service-install
        sudo #{bin}/clash-verge-service-uninstall   # 卸载服务
    EOS
  end

  test do
    assert_path_exists bin/"clash-verge"
    assert_match(/\d+\.\d+/, shell_output("#{bin}/verge-mihomo -v"))
  end
end
