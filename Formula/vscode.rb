class Vscode < Formula
  desc "微软官方代码编辑器（Linux 官方构建）"
  homepage "https://code.visualstudio.com/"
  version "1.142.0"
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
      url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/6d62b1d5dace93a33b3a6d3eca1317bd5e15bcb1/code-stable-arm64-1792034875.tar.gz"
      sha256 "cb4ce5183a29b1a13aeb6409d5430c896fa35aad21097be1f874fbb4cf1e7e62"
    end
    on_intel do
      url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/6d62b1d5dace93a33b3a6d3eca1317bd5e15bcb1/code-stable-x64-1792034917.tar.gz"
      sha256 "fcc1ccb435685adcc748287bbde524589569deedb6b4ad5560071583cbe00ae0"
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
    (share/"pixmaps").install libexec/"resources/app/resources/linux/code.png" => "vscode.png"
    applications = share/"applications"
    applications.mkpath
    (applications/"code.desktop").write <<~EOS
      [Desktop Entry]
      Name=Visual Studio Code
      Comment=Code Editing. Redefined.
      GenericName=Text Editor
      Exec=#{bin}/code --ozone-platform=wayland %F
      Icon=#{share}/pixmaps/vscode.png
      Type=Application
      StartupNotify=false
      StartupWMClass=code
      Categories=Development;TextEditor;IDE;
      MimeType=text/plain;inode/directory;application/x-code-workspace;
      Actions=new-empty-window;

      [Desktop Action new-empty-window]
      Name=New Empty Window
      Exec=#{bin}/code --ozone-platform=wayland --new-window %F
      Icon=#{share}/pixmaps/vscode.png
    EOS

    # chrome-sandbox 需 root 属主 + SUID 位，否则 GUI 启动直接崩溃（FATAL: SUID sandbox helper）
    # 属主仍为安装用户时（多用户/容器环境常见）还需：sudo chown root:root 该文件
    chmod 04755, libexec/"chrome-sandbox"
  end

  def caveats
    <<~EOS
      GUI 启动需系统提供桌面库（libgtk-3、libnss3、libasound2 等）。
      桌面入口默认强制原生 Wayland（--ozone-platform=wayland，禁止 X11/XWayland）。
      Xorg 会话下如需回退 X11，编辑 #{share}/applications/code.desktop 去掉该参数。
      如启动报 chrome-sandbox 权限错误（属主非 root 时会出现），执行：
        sudo chown root:root #{libexec}/chrome-sandbox
      或临时加 `code --no-sandbox` 绕过（不推荐，降低安全性）。
      装中文语言包后界面仍是英文：编辑 ~/.vscode/argv.json 加一行 "locale": "zh-cn"，
      并完全重启 VSCode（argv.json 仅在启动时读取）。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/code --version")
  end
end
