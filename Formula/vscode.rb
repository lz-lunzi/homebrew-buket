class Vscode < Formula
  desc "微软官方代码编辑器（Linux 官方构建）"
  homepage "https://code.visualstudio.com/"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 包；
  # arm64 在 on_linux on_arm 中 override。
  url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/c1c08d4bc39acf595a956a93846b9cd257d466af/code-stable-x64-1796795888.tar.gz"
  version "1.150.0"
  sha256 "eec9b2fef7f202ea964c29f4ad27a0925f5980e4b9932207a6555cd875661105"

  license "MIT"

  # 常量避免 LivecheckUrlSymbol 把它误判为 stable url（stable 在 on_* 内）
  RELEASES_URL = "https://update.code.visualstudio.com/api/releases/stable".freeze

  livecheck do
    url RELEASES_URL
    strategy :json, &:first
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/c1c08d4bc39acf595a956a93846b9cd257d466af/code-stable-arm64-1796795932.tar.gz"
      sha256 "5aba3c2d13be3700f0b69e33468d63b9be8eccd1e23b5b7d4dcb3162389b1858"
    end
    on_intel do
      url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/c1c08d4bc39acf595a956a93846b9cd257d466af/code-stable-x64-1796795888.tar.gz"
      sha256 "eec9b2fef7f202ea964c29f4ad27a0925f5980e4b9932207a6555cd875661105"
    end
  end

  def install
    # Homebrew may already strip the single top-level dir on unpack; fall back to buildpath.
    appdir = Dir[buildpath/"VSCode-linux-*"].first || buildpath
    libexec.install Dir[appdir/"*"]
    bin.install_symlink libexec/"bin/code" => "code"
    bin.install_symlink libexec/"bin/code-tunnel" => "code-tunnel"

    bash_completion.install libexec/"resources/completions/bash/code"
    zsh_completion.install libexec/"resources/completions/zsh/_code"

    # 图标 + 桌面入口，使 code 出现在应用菜单/停靠栏
    # 路径用 opt_* 稳定软链，不能用 bin/share —— 后者 install 期展开为带版本号的
    # Cellar 路径，brew upgrade 后旧版本被 cleanup 删除，桌面文件图标即失效
    (share/"pixmaps").install libexec/"resources/app/resources/linux/code.png" => "vscode.png"
    applications = share/"applications"
    applications.mkpath
    (applications/"code.desktop").write <<~EOS
      [Desktop Entry]
      Name=Visual Studio Code
      Comment=Code Editing. Redefined.
      GenericName=Text Editor
      Exec=#{opt_bin}/code --ozone-platform=wayland %F
      Icon=#{opt_share}/pixmaps/vscode.png
      Type=Application
      StartupNotify=false
      StartupWMClass=code
      Categories=Development;TextEditor;IDE;
      MimeType=text/plain;inode/directory;application/x-code-workspace;
      Actions=new-empty-window;

      [Desktop Action new-empty-window]
      Name=New Empty Window
      Exec=#{opt_bin}/code --ozone-platform=wayland --new-window %F
      Icon=#{opt_share}/pixmaps/vscode.png
    EOS
  end

  def caveats
    <<~EOS
      GUI 启动需系统提供桌面库（libgtk-3、libnss3、libasound2 等）。
      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，禁止 X11/XWayland）。
      Xorg 会话下如需回退 X11，编辑 #{share}/applications/code.desktop 去掉该参数。
      Ubuntu 23.10+ 限制非特权 user namespace，需一次性装 AppArmor profile 才能启用沙盒
      （否则启动报 SUID sandbox helper 错误）。profile 覆盖所有版本，升级无需重做：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 `code --no-sandbox` 绕过，等于关闭安全沙盒。
      装中文语言包后界面仍是英文：编辑 ~/.vscode/argv.json 加一行 "locale": "zh-cn"，
      并完全重启 VSCode（argv.json 仅在启动时读取）。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/code --version")
  end
end