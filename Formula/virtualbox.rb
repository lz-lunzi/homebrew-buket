class Virtualbox < Formula
  desc "Powerful x86 virtualization for enterprise as well as home use"
  homepage "https://www.virtualbox.org/"
  url "https://download.virtualbox.org/virtualbox/7.2.22/VirtualBox-7.2.22-175245-Linux_amd64.run"
  version "7.2.22"
  sha256 "cdaa722cbb751b812119b6b35f5601b3bb64afdc4726936ffe5824128a3ee7db"
  license "GPL-2.0-only"

  livecheck do
    skip "下载地址同时包含版本号与 build 号（如 175154），无法从版本号推导，需手动更新"
  end

  depends_on arch: :x86_64
  depends_on :linux

  # 官方 Linux 分发为 makeself 自解压安装器；此处解包后取用户态文件树。
  def install
    run = Dir["VirtualBox-*.run"].first
    odie "未找到 VirtualBox .run 安装器" unless run

    # --noexec 只解出安装脚本与内层 VirtualBox.tar.bz2，不执行安装
    system "sh", run, "--noexec", "--target", "unpacked"
    Dir.chdir("unpacked") do
      safe_system "tar", "-xjf", "VirtualBox.tar.bz2"
      # 内层 tar 解出后与安装脚本同目录，一并装入 libexec；去掉重复的大 tar
      libexec.install Dir["*"].reject { |f| f.end_with?(".tar.bz2") }
    end

    # 官方二进制 RPATH 硬编码 /opt/VirtualBox，装到 brew 目录后需环境变量补偿
    %w[VirtualBox VBoxManage VBoxHeadless VBoxSDL VBoxBalloonCtrl VBoxAutostart
       VBoxBugReport VBoxDTrace].each do |exe|
      next unless (libexec/exe).exist?

      (bin/exe).write <<~SH
        #!/bin/sh
        export VBOX_APP_HOME="#{libexec}"
        export LD_LIBRARY_PATH="#{libexec}${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        export QT_PLUGIN_PATH="#{libexec}/plugins${QT_PLUGIN_PATH:+:$QT_PLUGIN_PATH}"
        exec "#{libexec}/#{exe}" "$@"
      SH
    end

    # 桌面入口：官方 Exec=VirtualBox（无绝对路径），图标在 icons/ 多尺寸目录
    # Exec 用 opt_bin 稳定软链，不能用 bin —— 后者 install 期展开为带版本号的
    # Cellar 路径，brew upgrade 后旧版本被 cleanup 删除，桌面文件即失效
    if (libexec/"virtualbox.desktop").exist?
      (share/"applications").install libexec/"virtualbox.desktop"
      inreplace share/"applications/virtualbox.desktop",
                "Exec=VirtualBox %U", "Exec=#{opt_bin}/VirtualBox %U"
    end
    if (libexec/"icons").directory?
      (libexec/"icons").each_child do |d|
        next unless d.directory?

        dir = share/"icons/hicolor/#{d.basename}"
        pngs = Dir[d/"virtualbox.png"]
        (dir.install pngs) if pngs.any?
        svg = d/"virtualbox.svg"
        (dir.install svg) if svg.exist?
      end
    end
  end

  def caveats
    <<~EOS
      VirtualBox 需要 root 加载内核模块 vboxdrv 并创建 /dev/vboxdrv，Homebrew
      无权限自动完成。请手动执行一次（会提示输入 sudo 密码）：
        sudo env INSTALL_DIR=#{opt_libexec} LD_LIBRARY_PATH=#{opt_libexec} \
          #{opt_libexec}/vboxdrv.sh setup
      （重装/升级后需重新执行；当前用户需在 vboxusers 组内才能访问设备：）
        sudo groupadd -f vboxusers && sudo usermod -aG vboxusers "$USER"

      若内核头文件缺失导致编译失败，请先安装对应发行版的内核头
      （如 linux-headers / kernel-devel）。未加载内核模块时 GUI 仍可启动，
      但无法开机任何虚拟机。usermod 加组后需注销重登生效。
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/VBoxManage --version")
  end
end
