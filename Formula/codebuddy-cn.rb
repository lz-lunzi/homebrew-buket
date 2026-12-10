class CodebuddyCn < Formula
  desc "腾讯 CodeBuddy CN AI IDE（Linux 官方构建）"
  homepage "https://www.codebuddy.ai"
  version "4.12.0.37847260-b4c35ed0"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 包；
  # arm64 在 on_linux on_arm 中 override。
  url "https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-#{version}-cn.deb"
  sha256 "1d6d88eb13bb04f4953fc3702130f28cd8bb8b0a5688cd5023230ff2cfcdf7f0"

  license all_of: ["MIT", "LicenseRef-Proprietary"]

  livecheck do
    url "https://copilot.tencent.com/v2/update?platform=ide-linux-x64&version=1.0.0&x-machine-id=default"
    regex(%r{/CodeBuddy[._-]linux-x64[._-]v?(\d+(?:\.\d+)+-\h+)[._-]cn\.deb}i)
    strategy :json do |json, regex|
      match = json["url"]&.match(regex)
      next if match.blank?

      match[1]
    end
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://download.codebuddy.cn/aiide/linux-arm64/CodeBuddy-linux-arm64-#{version}-cn.deb"
      sha256 "13277ebeab69b83441098d07ffdcfe954eb2cd1149c93964afa07d2812afe0b0"
    end
    on_intel do
      url "https://download.codebuddy.cn/aiide/linux-x64/CodeBuddy-linux-x64-#{version}-cn.deb"
      sha256 "1d6d88eb13bb04f4953fc3702130f28cd8bb8b0a5688cd5023230ff2cfcdf7f0"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 clash-verge-rev/zerotier-one）。
    # 注意：deb 路径必须在 Dir.chdir 外展开，块内 expand_path 会得到 pkg/<deb>，ar exit 9。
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

    appdir = pkg/"usr/share/buddycn"
    libexec.install Dir[appdir/"*"]
    bin.install_symlink libexec/"bin/buddycn" => "buddycn"
    bin.install_symlink libexec/"bin/buddycn-desktop" => "buddycn-desktop"

    # 图标 + 桌面入口，使应用出现在应用菜单；Exec 走 buddycn-desktop（bin/buddycn 是
    # cli.js CLI shim，进程模型不同）。路径用 opt_* 稳定软链，不能用 bin/share ——
    # 后者 install 期展开为带版本号的 Cellar 路径，brew upgrade 后图标/入口即失效。
    (share/"pixmaps").install pkg/"usr/share/pixmaps/buddycn.png"
    applications = share/"applications"
    applications.mkpath
    (applications/"codebuddy-cn.desktop").write <<~EOS
      [Desktop Entry]
      Name=CodeBuddy CN
      Comment=Code Editing. Redefined.
      GenericName=Text Editor
      Exec=#{opt_libexec}/bin/buddycn-desktop --ozone-platform=wayland %F
      Icon=#{opt_share}/pixmaps/buddycn.png
      Type=Application
      StartupNotify=false
      StartupWMClass=CodeBuddy CN
      Categories=TextEditor;Development;IDE;
      MimeType=application/x-buddycn-workspace;
      Actions=new-empty-window;
      Keywords=vscode;

      [Desktop Action new-empty-window]
      Name=New Empty Window
      Name[zh_CN]=新建空窗口
      Exec=#{opt_libexec}/bin/buddycn-desktop --ozone-platform=wayland --new-window %F
      Icon=#{opt_share}/pixmaps/buddycn.png
    EOS
    (applications/"codebuddy-cn-url-handler.desktop").write <<~EOS
      [Desktop Entry]
      Name=CodeBuddy CN - URL Handler
      Comment=Code Editing. Redefined.
      GenericName=Text Editor
      Exec=#{opt_libexec}/bin/buddycn --open-url %U
      Icon=#{opt_share}/pixmaps/buddycn.png
      Type=Application
      NoDisplay=true
      StartupNotify=true
      Categories=Utility;TextEditor;Development;IDE;
      MimeType=x-scheme-handler/codebuddycn;
      Keywords=vscode;
    EOS
  end

  def caveats
    <<~EOS
      GUI 启动需系统提供桌面库（libgtk-3、libnss3、libasound2 等，同 deb Depends）。
      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，本机为纯 Wayland 无 X）；
      Xorg 会话如需回退，编辑 #{share}/applications/codebuddy-cn.desktop 去掉该参数。
      Ubuntu 23.10+ 限制非特权 user namespace，需一次性装 AppArmor profile 才能启用沙盒
      （否则启动报 SUID sandbox helper 错误）。profile 覆盖所有版本，升级无需重做：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 \`buddycn --no-sandbox\` 绕过，等于关闭安全沙盒。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/buddycn --version")
  end
end
