class MicrosoftEdge < Formula
  desc "微软官方 Chromium 内核网页浏览器"
  homepage "https://www.microsoft.com/edge"
  url "https://packages.microsoft.com/repos/edge/pool/main/m/microsoft-edge-stable/microsoft-edge-stable_159.0.4402.55-1_amd64.deb"
  version "159.0.4402.55"
  sha256 "8795ce60b8125b5d9c8d8a9a2e87553f9fee923de8231ff2eacba2f423f214bb"
  license :cannot_represent

  livecheck do
    url "https://packages.microsoft.com/repos/edge/pool/main/m/microsoft-edge-stable/"
    regex(/microsoft-edge-stable[._-]v?(\d+(?:\.\d+)+)-1_amd64\.deb/i)
  end

  depends_on arch: :x86_64
  depends_on :linux

  def install
    # Homebrew 无 .deb 解包支持，deb 会以原始文件形式留在 buildpath，手动 ar + tar 解出
    deb = Dir[buildpath/"*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", File.expand_path(deb)
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      safe_system "tar", "-xf", data_tar
    end

    # 主体在 /opt/microsoft/msedge：wrapper 脚本 microsoft-edge 通过 readlink 定位真实二进制 msedge
    app = pkg/"opt/microsoft/msedge"
    libexec.install Dir[app/"*"]
    bin.install_symlink libexec/"microsoft-edge" => "microsoft-edge"
    bin.install_symlink libexec/"microsoft-edge" => "microsoft-edge-stable"

    # 桌面入口（Exec / Icon 改为 Homebrew prefix 内路径；deb 未带 hicolor 图标，用包内 logo）
    # 路径必须用 opt_* 稳定软链，不能用 bin/libexec —— 后者 install 期展开为带版本号的
    # Cellar 路径，brew upgrade 后旧版本被 cleanup 删除，桌面文件图标即失效
    applications = share/"applications"
    applications.install pkg/"usr/share/applications/microsoft-edge.desktop"
    applications.install pkg/"usr/share/applications/com.microsoft.Edge.desktop"
    inreplace applications.glob("*.desktop"),
              "Exec=/usr/bin/microsoft-edge-stable",
              "Exec=#{opt_bin}/microsoft-edge-stable --ozone-platform=wayland"
    inreplace applications.glob("*.desktop"),
              "Icon=microsoft-edge", "Icon=#{opt_libexec}/product_logo_256.png"

    man1.install pkg/"usr/share/man/man1/microsoft-edge.1.gz"
    man1.install pkg/"usr/share/man/man1/microsoft-edge-stable.1.gz"
  end

  def caveats
    <<~EOS
      运行需系统提供的桌面库（libgtk-3、libnss3、libasound2 等），请用系统包管理器安装。
      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，禁止 X11/XWayland）。
      Xorg 会话下如需回退 X11，编辑 #{share}/applications/*.desktop 去掉该参数。
      Ubuntu 23.10+ 限制非特权 user namespace，需一次性装 AppArmor profile 才能启用沙盒
      （否则启动即崩溃，点击链接无法唤起 Edge）。profile 覆盖所有版本，升级无需重做：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 `microsoft-edge --no-sandbox` 绕过，等于关闭安全沙盒。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/microsoft-edge --version")
  end
end
