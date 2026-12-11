class QoderCn < Formula
  desc "Qoder CN 桌面版（Linux 官方 deb 构建，非 CLI）"
  homepage "https://qoder.cn/"
  version "0.6.8"

  # Linux-only：官方 homebrew/cask 的 qoder-cn 只覆盖 macOS，这里补 Linux .deb。
  # 顶层 url/sha256 为 tap 解析占位，指向 linux-amd64；
  # 哈希取自官方电子更新清单 https://static.qoder.com.cn/qoder-app/releases/latest-linux.yml
  url "https://static.qoder.com.cn/qoder-app/releases/0.6.8/Qoder-CN-linux-amd64.deb"
  sha256 "6cbdc2214c5f1d12c9dde2b8ed95950b2147884bcc93eb4759edc2a9971dec40"

  license :cannot_represent

  livecheck do
    url "https://static.qoder.com.cn/qoder-app/releases/latest-linux.yml"
    strategy :electron_builder
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://static.qoder.com.cn/qoder-app/releases/0.6.8/Qoder-CN-linux-arm64.deb"
      sha256 "1c26d86d047e4fde920921a738097f2eda726a1215aeb0ca0e8bdc1d12f63872"
    end
    on_intel do
      url "https://static.qoder.com.cn/qoder-app/releases/0.6.8/Qoder-CN-linux-amd64.deb"
      sha256 "6cbdc2214c5f1d12c9dde2b8ed95950b2147884bcc93eb4759edc2a9971dec40"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar（同 codebuddy-cn/workbuddy）。
    # deb 路径必须在 Dir.chdir 外展开，块内 expand_path 会得到 pkg/<deb>，ar exit 9。
    deb = Dir["*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb
    deb = File.expand_path(deb)

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", deb
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      if data_tar.to_s.end_with?(".xz")
        safe_system "tar", "-xJf", data_tar
      elsif data_tar.to_s.end_with?(".gz")
        safe_system "tar", "-xzf", data_tar
      elsif data_tar.to_s.end_with?(".zst")
        safe_system "tar", "--zstd", "-xf", data_tar
      else
        safe_system "tar", "-xf", data_tar
      end
    end

    # Electron 主体通常在 /opt/<AppName>。动态取，避免把具体 app 目录名写死。
    opt_dir = Dir[pkg/"opt/*"].find { |d| File.directory?(d) && Dir[d/"*"].any? }
    odie "deb 中未找到 /opt 应用目录" unless opt_dir
    libexec.install Dir[opt_dir/"*"]

    # 主可执行文件：优先常见命名，再在 libexec 顶层找名字含 qoder 的可执行文件。
    exe = %w[qoder-cn Qoder-CN qoder Qoder].map { |n| libexec/n }.find { |f| f.file? && f.executable? }
    exe ||= Dir[libexec/"*"].find { |f| f.file? && f.executable? && f.basename.to_s.match?(/qoder/i) }
    odie "未找到 Qoder 主可执行文件" unless exe
    bin.install_symlink exe => "qoder-cn"

    # 图标 + 官方 desktop 入口；Exec 改为 brew 软链，路径用 opt_* 避免升级后失效。
    Dir[pkg/"usr/share/icons/hicolor/*/apps/*"].each do |icon|
      size = File.basename(File.dirname(File.dirname(icon)))
      (share/"icons/hicolor"/size/"apps").install icon
    end
    desktop = Dir[pkg/"usr/share/applications/*.desktop"].first
    if desktop
      name = File.basename(desktop)
      (share/"applications").install desktop
      inreplace share/"applications"/name, /^Exec=.*$/, "Exec=#{opt_bin}/qoder-cn --ozone-platform=wayland %F"
    end
  end

  def caveats
    <<~EOS
      Qoder CN 桌面版（非 CLI）。官方 cask qoder-cn 仅覆盖 macOS，Linux 请用本 formula。

      GUI 需系统提供 libgtk-3、libnss3、libsecret 等（deb Depends 列出的库）。
      桌面入口默认强制原生 Wayland；Xorg 会话如需回退，编辑 #{share}/applications/*.desktop 去掉 --ozone-platform。
      Ubuntu 23.10+ 若启动报 SUID sandbox helper 错误，需为 brew Cellar 下该二进制装 AppArmor profile
      放行 user namespace；不要用 --no-sandbox 绕过（等于关闭沙盒）。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/qoder-cn --version")
  end
end
