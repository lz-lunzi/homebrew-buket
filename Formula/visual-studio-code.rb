class VisualStudioCode < Formula
  desc "微软开源的跨平台代码编辑器"
  homepage "https://code.visualstudio.com/"
  version "1.141.0-1791276758"
  license "MIT"

  livecheck do
    skip "版本号与 commit hash / build id 绑定，无法从 URL 推导新下载地址"
  end

  depends_on :linux

  on_linux do
    on_intel do
      url "https://vscode.download.prss.microsoft.com/dbazure/download/stable/2a59476c9bfcb90b3ddc372c36762471b7dfad1c/code_1.141.0-1791276758_amd64.deb"
      sha256 "d0ff4f7702957d897d2e06956f8d42a08250c5df8339de3bec8190e56f726277"
    end
  end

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
      safe_system "tar", "-xJf", data_tar
    end

    app = pkg/"usr/share/code"
    libexec.install Dir[app/"*"]
    bin.install_symlink libexec/"bin/code"

    # 桌面入口（修正 Exec / Icon 为 Homebrew prefix 内路径）
    applications = share/"applications"
    applications.install pkg/"usr/share/applications/com.microsoft.VSCode.desktop"
    applications.install pkg/"usr/share/applications/com.microsoft.VSCode.UrlHandler.desktop"
    inreplace applications.glob("*.desktop"),
              "Exec=/usr/share/code/code", "Exec=#{bin}/code"
    inreplace applications.glob("*.desktop"),
              "Icon=vscode", "Icon=#{share}/pixmaps/vscode.png"

    (share/"pixmaps").install pkg/"usr/share/pixmaps/vscode.png"
    (share/"mime/packages").install pkg/"usr/share/mime/packages/code-workspace.xml"
    (share/"appdata").install pkg/"usr/share/appdata/com.microsoft.VSCode.appdata.xml"

    bash_completion.install pkg/"usr/share/bash-completion/completions/code"
    zsh_completion.install pkg/"usr/share/zsh/vendor-completions/_code"
  end

  def caveats
    <<~EOS
      运行需系统提供的桌面库（libgtk-3、libnss3、libasound2 等），请用系统包管理器安装。
      若启动报 chrome-sandbox 权限错误，可执行：
        sudo chown root:root #{libexec}/chrome-sandbox && sudo chmod 4755 #{libexec}/chrome-sandbox
      或临时使用 `code --no-sandbox`。
    EOS
  end

  test do
    assert_match version.to_s.split("-").first, shell_output("#{bin}/code --version")
  end
end
