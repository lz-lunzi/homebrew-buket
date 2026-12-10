class Workbuddy < Formula
  desc "腾讯 AI Agent 办公工作台（Linux 官方 deb 构建，更新 API 抓自官网 JS）"
  homepage "https://www.workbuddy.cn/"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 包；
  # arm64 在 on_linux on_arm 中 override。
  url "https://download.codebuddy.cn/workbuddy/saas/linux-x64-deb/WorkBuddy-linux-x64-deb-5.11.8.45417984-2cb2a2cb.deb"
  version "5.11.8.45417984"
  sha256 "916d1a8e08f33b0b6376d6fe99d30fe3e15ba680a03f7ebe50237ee8d7576a22"

  license :cannot_represent

  # 官网更新 API（-www.workbuddy.cn/v2/update）直接返回 version 字段；
  # 注意不要带 version= 参数（会走「限版本升级路径」，只给旧版），裸平台名才是最新版。
  livecheck do
    url "https://www.workbuddy.cn/v2/update?platform=workbuddy-linux-x64-deb"
    strategy :json do |json|
      json["version"]
    end
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://download.codebuddy.cn/workbuddy/saas/linux-arm64-deb/WorkBuddy-linux-arm64-deb-5.11.8.45417984-2cb2a2cb.deb"
      sha256 "1981b6665fcc1d1a356c438c54236c1d0e4559b40f5430da48da166e74113e3a"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 vscode/clash-verge-rev）。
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
      safe_system "tar", "-xzf", data_tar if data_tar.end_with?(".gz")
    end

    # Electron 主体整体装进 libexec；bin 软链的 workbuddy 无论经 keg 还是 prefix
    # 解析 real path 都能命中同目录 resources（同 clash-verge-rev 结论）。
    libexec.install Dir[pkg/"opt/WorkBuddy/*"]
    bin.install_symlink libexec/"workbuddy"

    # 图标 + 官方 desktop 入口；路径用 opt_* 稳定软链，避免升级后文件失效
    Dir[pkg/"usr/share/icons/hicolor/*/apps/*.png"].each do |icon|
      size = File.basename(File.dirname(File.dirname(icon)))
      (share/"icons/hicolor"/size/"apps").install icon
    end
    desktop = pkg/"usr/share/applications/workbuddy.desktop"
    if desktop.exist?
      (share/"applications").install desktop
      inreplace share/"applications/workbuddy.desktop",
                "Exec=/opt/WorkBuddy/workbuddy", "Exec=#{opt_bin}/workbuddy --ozone-platform=wayland"
    end
  end

  def caveats
    <<~EOS
      WorkBuddy 是 Electron 桌面应用，需系统提供 libgtk-3、libnss3、libsecret 等
      （deb Depends 列出的那批库，apt 自行安装）。

      Ubuntu 23.10+ 限制非特权 user namespace，需一次性装 AppArmor profile 才能
      启用沙盒（profile 覆盖所有版本，升级无需重做）：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 `workbuddy --no-sandbox` 绕过，等于关闭安全沙盒。

      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，禁止 X11/XWayland）；
      Xorg 会话下如需回退，编辑 #{share}/applications/workbuddy.desktop 去掉该参数。
    EOS
  end

  test do
    assert_path_exists bin/"workbuddy"
    assert_match version.to_s, (libexec/"version").read
  end
end
