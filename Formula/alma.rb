class Alma < Formula
  desc "AI agent harness and the GUI client for herdr（Tauri deb 解包）"
  homepage "https://alma.now"
  url "https://github.com/yetone/alma-releases/releases/download/v0.4.3091/alma-0.4.3091-linux-amd64.deb"
  version "0.4.3110"
  sha256 "293713fcf2ed14d5f0bcd2ff45227091fa17dd32bd2186c07a8f604c4cdc1a83"
  license "MIT"

  livecheck do
    url "https://github.com/yetone/alma-releases/releases"
    strategy :github_latest
  end

  depends_on :linux

  # 顶层给 amd64，ARM 在 on_linux/on_arm 中覆盖（上游发 arm64 deb）。
  on_linux do
    on_arm do
      url "https://github.com/yetone/alma-releases/releases/download/v0.4.3110/alma-0.4.3110-linux-arm64.deb"
      sha256 "ec02183074db5688ae5b5e9505f9c63a7eef3e2818e08c7ae86c40e3cbbd6386"
    end
  end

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
      safe_system "tar", "-xzf", data_tar if data_tar.end_with?(".gz")
      safe_system "tar", "-xJf", data_tar if data_tar.end_with?(".xz")
    end

    # /opt/alma（Tauri 应用目录）整体进 libexec
    libexec.install pkg/"opt/alma"
    # deb 的 /opt/alma 整目录进 libexec/alma，可执行二进制为 libexec/alma/alma
    bin.install_symlink libexec/"alma/alma" => "alma"

    # 图标：hicolor 全尺寸照装 + 最大尺寸进 pixmaps 供 desktop 稳定引用。
    # 用显式 cp —— brew 的 install 是 mv 语义，同一源文件只能 install 一次。
    icons = Dir.glob(pkg/"usr/share/icons/hicolor/*/apps/alma.png")
    biggest = icons.max_by { |i| File.basename(File.dirname(File.dirname(i))).sub("@2x", "").to_i }
    icons.each do |icon|
      size = File.basename(File.dirname(File.dirname(icon)))
      dir = share/"icons/hicolor/#{size}/apps"
      dir.mkpath
      FileUtils.cp icon, dir/"alma.png"
    end
    if biggest
      (share/"pixmaps").mkpath
      FileUtils.cp biggest, (share/"pixmaps")/"alma.png"
    end

    # 桌面入口重写 Exec/Icon 为 opt_* 稳定软链（deb 自带的绝对路径在 upgrade 后失效）
    (share/"applications").mkpath
    (share/"applications/alma.desktop").write <<~EOS
      [Desktop Entry]
      Name=Alma
      Comment=AI agent harness and the GUI client for herdr
      Exec=#{opt_bin}/alma %U
      Icon=#{opt_share}/pixmaps/alma.png
      Type=Application
      StartupWMClass=alma
      Categories=Development;
    EOS
  end

  def caveats
    <<~EOS
      GUI 启动需系统提供桌面库（deb Depends：libgtk-3、libwebkit2gtk-4.1），Homebrew 不自动补齐：
        sudo apt-get install libgtk-3-0 libwebkit2gtk-4.1-0
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/alma --version")
  end
end
