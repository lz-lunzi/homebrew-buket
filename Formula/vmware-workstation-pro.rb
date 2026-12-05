class VmwareWorkstationPro < Formula
  desc "Run multiple operating systems as virtual machines (Workstation Pro)"
  homepage "https://www.vmware.com/products/desktop-hypervisor/workstation-and-fusion"
  # Broadcom 已关闭免登录直链：官方 CDS 仅剩 info-only，downloads*.broadcom.com
  # 全部 302→OAuth 或 403。这里改用与 AUR vmware-workstation 同源的 archive.org
  # 官方 bundle 镜像（makeself 头部与 sha256 均与上游一致）。
  url "https://archive.org/download/VMware-Workstation-Full-26H1u1-25688693.x86_64/VMware-Workstation-Full-26H1u1-25688693.x86_64.bundle"
  version "26H1u1"
  sha256 "da823c853cc7e57be7b9b070c8aed20fe9d75fd519ae6f175ab1dafc7283002e"
  license :cannot_represent

  livecheck do
    skip "Broadcom 停止免登录分发，官方 CDS 仅剩 info-only；镜像由 archive.org 提供，需手动更新"
  end

  depends_on arch: :x86_64
  depends_on :linux

  # 官方 Linux 分发为 makeself 自解压 bundle，内部是若干组件目录，
  # 每个组件带 lib/ 与 bin/，需按官方 /usr/lib/vmware 布局合并。
  def install
    bundle = Dir["VMware-Workstation-Full-*.bundle"].first
    odie "未找到 VMware Workstation bundle" unless bundle

    extracted = buildpath/"extracted"
    # --extract 只解出文件树，不执行安装、不写 /etc
    system "bash", bundle, "--extract", extracted

    # ---- 合并 libdir（官方 /usr/lib/vmware）到 libexec/vmware ----
    vmdir = libexec/"vmware"
    vmdir.mkpath
    %w[
      vmware-workstation
      vmware-vmx
      vmware-other-apps
      vmware-vprobe
      vmware-network-editor
    ].each do |component|
      src = extracted/component/"lib"
      next unless src.directory?

      system "cp", "-a", "#{src}/.", vmdir.to_s
    end

    # 以下目录是各组件 lib/ 的同级，不在上面的合并里
    # roms：虚拟机固件；systemd/etc：init 脚本与 modprobe 配置
    %w[roms systemd etc].each do |sub|
      src = extracted/"vmware-vmx"/sub
      system "cp", "-a", src.to_s, vmdir.to_s if src.directory?
    end
    # setup/vmware-config：util.sh 与 init.d 都会调它读取内核设置
    (vmdir/"setup").mkpath
    (extracted/"vmware-player-setup").children.each { |f| (vmdir/"setup").install f }

    # 官方把各入口软链到 appLoader；libdir/bin 里已有真实程序的不动
    %w[
      licenseTool vmware vmware-app-control vmware-enter-serial vmware-fuseUI
      vmware-gksu vmware-modconfig vmware-modconfig-console vmware-mount
      vmware-netcfg vmware-setup-helper vmware-tray vmware-vmblock-fuse
      vmware-vprobe vmware-zenity
    ].each do |name|
      next if (vmdir/"bin"/name).exist?

      (vmdir/"bin").install_symlink "appLoader" => name
    end

    # ---- 用户命令到 bin ----
    %w[
      vmware-workstation/bin
      vmware-vmx/bin
      vmware-vmx/sbin
      vmware-vprobe/bin
      vmware-vix-core/bin
    ].each do |rel|
      src = extracted/rel
      next unless src.directory?

      src.children.each { |f| bin.install f }
    end

    # usbarbitrator 的 bin 要落在 libdir（官方 /usr/lib/vmware/bin），
    # 再由 bin 软链过去；直接铺到 bin 会让下面的软链悬空
    system "cp", "-a", "#{extracted}/vmware-usbarbitrator/bin", vmdir.to_s
    system "cp", "-a", "#{extracted}/vmware-usbarbitrator/etc", vmdir.to_s
    system "cp", "-a", "#{extracted}/vmware-usbarbitrator/systemd", vmdir.to_s

    # appLoader 入口工具：libdir/bin 里是 ->appLoader 软链，bin 下再建一层用户入口
    # （官方在 /usr/bin 也放这些软链，桌面文件 Exec 直接指向它们）
    %w[vmrest vmware-fuseUI vmware-mount vmware-netcfg vmware-usbarbitrator].each do |name|
      bin.install_symlink opt_libexec/"vmware/bin/#{name}" => name
    end

    # ---- vix / ovftool / installer 独立子树 ----
    vixdir = libexec/"vmware-vix"
    vixdir.mkpath
    (extracted/"vmware-vix-core"/"lib").children.each { |f| system "cp", "-a", f.to_s, vixdir.to_s }
    system "cp", "-a", "#{extracted}/vmware-vix-core/vixwrapper-config.txt", vixdir.to_s
    system "cp", "-a", "#{extracted}/vmware-vix-lib-Workstation1700/lib/Workstation-17.0.0", vixdir.to_s
    (extracted/"vmware-vix-core"/"include").children.each { |f| (include/"vmware-vix").install f }
    (extracted/"vmware-vix-core"/"doc").children.each { |f| (share/"doc/vmware-vix").install f }
    # 用 opt_* 稳定软链：Cellar 路径带版本号，brew upgrade 后旧版被 cleanup 即失效
    lib.install_symlink opt_libexec/"vmware-vix/libvixAllProducts.so" => "libvixAllProducts.so"

    ovftool = libexec/"vmware-ovftool"
    ovftool.mkpath
    system "cp", "-a", "#{extracted}/vmware-ovftool/.", ovftool.to_s
    bin.install_symlink opt_libexec/"vmware-ovftool/ovftool" => "ovftool"

    installer = libexec/"vmware-installer"
    installer.mkpath
    %w[python sopython vmis vmis-launcher vmware-installer vmware-installer.py
       vmware-uninstall vmware-uninstall-downgrade bootstrap manifest.xml
       cdsHelper vmware-cds-helper].each do |f|
      src = extracted/"vmware-installer"/f
      system "cp", "-a", src.to_s, installer.to_s if src.exist?
    end

    # bundle 内部分文件不带可执行位（appLoader、ovftool、installer、init 脚本等），
    # 需显式补上（AUR 同样 chmod +x）；setuid 由 setup 脚本处理
    [vmdir/"bin", vmdir/"lib/bin", vixdir/"setup", vmdir/"setup"].each do |dir|
      next unless dir.directory?

      dir.children.each { |f| f.chmod 0755 }
    end
    [vmdir/"etc/init.d", vmdir/"scripts"].each do |dir|
      next unless dir.directory?

      dir.children.each { |f| f.chmod 0755 }
    end
    [ovftool/"ovftool", ovftool/"ovftool.bin",
     installer/"vmware-installer", installer/"vmis-launcher"].each do |f|
      f.chmod 0755 if f.exist?
    end

    # ---- 内核模块源码（vmmon/vmnet）与模块清单 ----
    # modules.xml 必须位于 libdir/modules/ 下，否则 vmware-modconfig 报
    # "Unable to load kernel module list"；source/*.tar 由 modconfig 编译。
    (vmdir/"modules").install extracted/"vmware-vmx/extra/modules.xml"

    # ---- 配置模板里的 @@ 占位符 ----
    # libconf 的 gdk-pixbuf loader 指向 libconf 自身路径
    inreplace vmdir/"libconf/etc/gtk-3.0/gdk-pixbuf.loaders",
              "@@LIBCONF_DIR@@", "#{opt_libexec}/vmware/libconf"

    # ---- /etc/vmware 配置模板（setup 脚本复制到 /etc/vmware）----
    etcdir = libexec/"etc/vmware"
    etcdir.mkpath
    (etcdir/"bootstrap").write <<~EOS
      PREFIX="#{opt_libexec}"
      BINDIR="#{opt_bin}"
      SBINDIR="#{opt_bin}"
      LIBDIR="#{opt_libexec}"
      DATADIR="#{opt_libexec}/vmware/share"
      SYSCONFDIR="/etc"
      DOCDIR="#{opt_libexec}/vmware/doc"
      MANDIR="#{opt_libexec}/vmware/man"
      INCLUDEDIR="#{opt_include}"
      INITDIR=""
      INITSCRIPTDIR="#{opt_libexec}/vmware/scripts"
    EOS
    (etcdir/"config").write <<~EOS
      .encoding = "UTF-8"
      product.name = "VMware Workstation"
      product.version = "26.0.1"
      product.buildNumber = "25688693"
      workstation.product.version = "26.0.1"
      player.product.version = "26.0.1"
      vix.config.version = "1"
      bindir = "#{opt_bin}"
      libdir = "#{opt_libexec}/vmware"
      vix.libdir = "#{opt_libexec}/vmware-vix"
      initscriptdir = "#{opt_libexec}/vmware/scripts"
      vmware.fullpath = "#{opt_bin}/vmware"
      authd.fullpath = "#{opt_bin}/vmware-authd"
      gksu.rootMethod = "su"
      NETWORKING = "yes"
      installerDefaults.autoSoftwareUpdateEnabled = "no"
      installerDefaults.dataCollectionEnabled = "no"
      installerDefaults.componentDownloadEnabled = "no"
      installerDefaults.transferVersion = "1"
      acceptOVFEULA = "yes"
      acceptEULA = "yes"
    EOS
    # /etc/vmware-installer/bootstrap 模板：VMISPYVERSION 是 installer 运行时
    # 必需变量，缺了它 vmware-installer 直接报错退出
    (etcdir/"vmware-installer-bootstrap").write <<~EOS
      VMWARE_INSTALLER="#{opt_libexec}/vmware-installer"
      VERSION="26.0.1"
      VMISVERSION="26.0.1"
      VMISBUILDNUM="25688693"
      VMISPYVERSION="314"
    EOS

    # ---- systemd 单元模板（把 @@INITSCRIPT@@ 替换为稳定 opt 路径）----
    systemd_dir = libexec/"etc/systemd"
    systemd_dir.mkpath
    {
      "vmware.service"               => "#{opt_libexec}/vmware/etc/init.d/vmware",
      "vmware-USBArbitrator.service" => "#{opt_libexec}/vmware/etc/init.d/vmware-USBArbitrator",
    }.each do |unit, init|
      (systemd_dir/unit).write (vmdir/"systemd"/unit).read.gsub("@@INITSCRIPT@@", init)
    end

    # ---- 桌面入口、图标、man、appdata ----
    applications = share/"applications"
    applications.install extracted/"vmware-workstation/share/applications/vmware-workstation.desktop"
    applications.install extracted/"vmware-network-editor-ui/share/applications/vmware-netcfg.desktop"
    inreplace applications/"vmware-workstation.desktop", "@@BINARY@@", "#{opt_bin}/vmware"
    inreplace applications/"vmware-netcfg.desktop", "@@BINARY@@", "#{opt_bin}/vmware-netcfg"
    # 官方 WM class 为 vmware / vmware-netcfg（对齐 AUR），非 desktop 文件名
    { "vmware-workstation.desktop" => "vmware",
      "vmware-netcfg.desktop"      => "vmware-netcfg" }.each do |file, wmclass|
      inreplace applications/file, /^(StartupNotify=.*)$/, "\\1\nStartupWMClass=#{wmclass}"
    end

    # 图标：整棵 hicolor 树（apps / mimetypes / scalable）原样合并
    %w[vmware-workstation vmware-other-apps vmware-network-editor-ui].each do |component|
      src = extracted/component/"share/icons"
      next unless src.directory?

      system "cp", "-a", "#{src}/.", (share/"icons").to_s
    end

    # man 与 appdata
    man1 = extracted/"vmware-workstation/man/man1"
    (share/"man/man1").install man1.children if man1.directory?
    appdata = extracted/"vmware-workstation/share/appdata"
    (share/"appdata").install appdata.children if appdata.directory?

    # ---- root 侧 setup 脚本（用户 sudo 执行一次）----
    (libexec/"vmware-setup.sh").write setup_script
    (libexec/"vmware-setup.sh").chmod 0755
    bin.install_symlink opt_libexec/"vmware-setup.sh" => "vmware-setup"
  end

  def setup_script
    <<~EOS
      #!/bin/bash
      # VMware Workstation Pro (Homebrew) root 侧一次性配置。
      # 需要 root：写入 /etc/vmware、设置 setuid、编译内核模块、启动服务。
      set -euo pipefail
      [ "$(id -u)" = 0 ] || { echo "请用 sudo 运行: sudo #{opt_bin}/vmware-setup" >&2; exit 1; }

      LIBEXEC="#{opt_libexec}"
      VMDIR="$LIBEXEC/vmware"
      BINDIR="#{opt_bin}"

      echo "==> 写入 /etc/vmware 与 /etc/vmware-installer"
      mkdir -p /etc/vmware /etc/vmware-installer
      cp -f "$LIBEXEC/etc/vmware/bootstrap" /etc/vmware/bootstrap
      cp -f "$LIBEXEC/etc/vmware/config" /etc/vmware/config
      ln -sfn "$VMDIR/icu" /etc/vmware/icu
      ln -sfn "$VMDIR/libconf" /etc/vmware/libconf
      cp -f "$LIBEXEC/etc/vmware/vmware-installer-bootstrap" /etc/vmware-installer/bootstrap

      echo "==> 设置 setuid 权限"
      # 只对真实二进制设 setuid；vmware-gksu 等是指向 appLoader 的软链，
      # chmod -R 或跟随软链会把 appLoader 本身设成 setuid，导致其内部 ldd
      # 自检失败（ldd returns status 127），所有 appLoader 入口全部崩溃。
      for exe in "$BINDIR/vmware-authd" \\
                 "$VMDIR/bin/vmware-vmx" "$VMDIR/bin/vmware-vmx-debug" \\
                 "$VMDIR/bin/vmware-vmx-stats"; do
        [ -f "$exe" ] || continue
        chown root:root "$exe"
        chmod 4755 "$exe"
      done

      echo "==> 安装 vmware.service（modconfig 会尝试停它，必须先存在）"
      install -m644 "$LIBEXEC/etc/systemd/vmware.service" /etc/systemd/system/vmware.service
      install -m644 "$LIBEXEC/etc/systemd/vmware-USBArbitrator.service" \
        /etc/systemd/system/vmware-USBArbitrator.service
      systemctl daemon-reload

      echo "==> 编译 vmmon/vmnet 内核模块"
      # 注：bundle 自带的 vmware-installer（打包 Python 3.14）在部分较新 glibc
      # 上于末尾 register 步骤崩溃，令 modconfig 返回非零，但模块已编译完成。
      # 因此以 .ko 是否生成来判定真正成败，而不是看退出码。
      "$BINDIR/vmware-modconfig" --console --install-all >/dev/null 2>&1 || true
      MODDIR="/lib/modules/$(uname -r)/misc"
      if [ ! -f "$MODDIR/vmmon.ko" ] || [ ! -f "$MODDIR/vmnet.ko" ]; then
        echo "错误：内核模块编译失败，请先安装内核头文件后重试：" >&2
        echo "  sudo apt install linux-headers-$(uname -r)" >&2
        exit 1
      fi
      # 新编译的 .ko 落在 /lib/modules/$(uname -r)/misc，必须 depmod 建索引，
      # 否则 modprobe 报 "Module vmmon not found"
      depmod -a

      echo "==> 生成默认虚拟网络（Bridged / Hostonly / NAT）"
      "$BINDIR/vmware-networks" --postinstall vmware-workstation,0,1 >/dev/null 2>&1 || true

      echo "==> 启动 vmware.service"
      systemctl enable --now vmware.service || true
      systemctl enable --now vmware-USBArbitrator.service || true

      echo "完成。首次运行请执行: vmware"
    EOS
  end

  def caveats
    <<~EOS
      VMware Workstation Pro 是深度系统集成软件：内核模块（vmmon/vmnet）、
      root 侧助手、/etc/vmware 配置都需 root 才能就位，Homebrew 不会自动执行。

      首次安装后执行一次（需要 sudo）：
        sudo #{opt_bin}/vmware-setup

      它会把 /etc/vmware 指向本 keg 的稳定路径（opt_libexec），完成 root 侧
      权限与内核模块编译，并启动 vmware.service。升级后重跑一次即可
      （opt 软链稳定，无需改路径）。

      依赖系统提供的内核头文件来编译模块，例如：
        sudo apt install linux-headers-$(uname -r)

      安装 guest 工具 ISO（可选，供虚拟机内安装 VMware Tools）：
        https://packages-prod.broadcom.com/tools/frozen/linux/linux.iso
      下载后放入 #{opt_libexec}/vmware/isoimages/linux.iso

      卸载：先 sudo rm -rf /etc/vmware /etc/vmware-installer \\
        /etc/systemd/system/vmware.service /etc/systemd/system/vmware-USBArbitrator.service，
      再 brew uninstall。
    EOS
  end

  test do
    assert_path_exists libexec/"vmware/bin/appLoader"
    assert_path_exists bin/"vmware"
    assert_predicate libexec/"vmware-setup.sh", :executable?
  end
end
