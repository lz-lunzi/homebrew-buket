class AgnesCode < Formula
  desc "爱思 Agnes Code 桌面客户端（Linux 官方 deb 构建）"
  homepage "https://agnes-ai.cn/agnescode"

  # Linux-only；上游 Linux 端发版滞后于 Win/mac（1.0.47 vs 1.1.2），版本以
  # latest-linux.yml 与 deb control 为准。CDN 只有 unversioned latest 固定路径，
  # 版本 bump 由 homebrew/scripts/update_agnes.rb 负责。官方只发 electron-updater
  # 的 sha512（latest-linux.yml），formula 仅支持 sha256；按 AGENTS「校验值获取
  # （禁止下载算哈希）」用 :no_check，不本地下载计算，完整性由版本 feed 保证。
  url "https://cos-agnes-code.agnes-ai.cn/release-cn/latest/AgnesCode.deb"
  version "1.0.47"
  sha256 :no_check

  license :cannot_represent

  livecheck do
    skip "No versioned URLs; see homebrew/scripts/update_agnes.rb"
  end

  depends_on :linux

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 workbuddy/vscode）。
    # 注意 ar x 的 deb 路径必须在 chdir 外展开（见 AGENTS.md 踩坑记录）。
    deb = Dir["*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb
    deb = File.expand_path(deb)

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", deb
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      safe_system "tar", "--zstd", "-xf", data_tar
    end

    # Electron 主体整体装进 libexec；bin 软链的实体无论经 keg 还是 prefix
    # 解析 real path 都能命中同目录 resources（同 workbuddy/clash-verge-rev 结论）。
    libexec.install Dir[pkg/"usr/lib/agnes/*"]
    %w[AgnesCode chrome_crashpad_handler chrome-sandbox].each do |f|
      chmod 0755, libexec/f if (libexec/f).exist?
    end
    bin.install_symlink libexec/"AgnesCode" => "agnescode"

    # deb 不带 desktop 入口和标准路径图标（图标在 resources 里），自写 desktop。
    icon = libexec/"resources/images/_orig_agnes_icons/icon.png"
    if icon.exist?
      (share/"icons/hicolor/512x512/apps").install icon => "agnescode.png"
    end
    (share/"applications/agnescode.desktop").write <<~EOS
      [Desktop Entry]
      Name=Agnes Code
      Exec=#{opt_bin}/agnescode --ozone-platform=wayland
      Terminal=false
      Type=Application
      Icon=#{share}/icons/hicolor/512x512/apps/agnescode.png
      StartupWMClass=AgnesCode
      Comment=AI coding desktop app by Agnes AI
      Categories=Development;
    EOS
  end

  def caveats
    <<~EOS
      Agnes Code（爱思办公）是 Electron 桌面应用，需系统提供 libgtk-3、libnss3、
      libsecret 等（deb Depends 列出的那批库，apt 自行安装）。

      Ubuntu 23.10+ 限制非特权 user namespace，需一次性装 AppArmor profile 才能
      启用沙盒（profile 覆盖所有版本，升级无需重做）：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 `agnescode --no-sandbox` 绕过，等于关闭安全沙盒。

      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，禁止 X11/XWayland）。
      注意：命令行版 CLI 与桌面版不通用（上游明确说明），CLI 未收录。
    EOS
  end

  # 不跑二进制：Electron GUI 在无头 CI 上会挂起，只验证文件布局。
  test do
    assert_path_exists bin/"agnescode"
    assert_path_exists libexec/"AgnesCode"
    assert_path_exists libexec/"resources/app.asar"
  end
end
