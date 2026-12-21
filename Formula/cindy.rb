class Cindy < Formula
  desc "Open-source AI agent linking devices, tasks, files and models (China build)"
  homepage "https://cindy.cn/"
  version "0.1.198"
  license "Apache-2.0"

  # 官方 Linux 只发 deb。cn / global 两套构建分开发布，此处收 cindy.cn 的 cn 版；
  # 版本与 sha256 由 update_multiarch.rb 从 GitHub release assets[].digest 更新。
  url "https://github.com/makecindy/cindy/releases/download/v0.1.198/cindy-0.1.198-linux-x64-cn.deb"
  sha256 "71d852f9fa188a0366dbe27a664bf70ba75fe986637ef0edbd5e02b9ae8166a7"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/makecindy/cindy/releases/download/v0.1.198/cindy-0.1.198-linux-arm64-cn.deb"
      sha256 "2f77c0a009c55700d0708ee2d25bac150e9029572298dda402435a29492c9e42"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出。注意 ar x 的 deb 路径
    # 必须在 chdir 外展开（见 AGENTS.md 踩坑记录）。
    deb = Dir["*.deb"].first
    odie "构建目录中未找到 deb 文件" unless deb
    deb = File.expand_path(deb)

    pkg = buildpath/"pkg"
    pkg.mkpath
    Dir.chdir(pkg) do
      safe_system "ar", "x", deb
      data_tar = Dir["data.tar.*"].first
      odie "deb 中未找到 data.tar" unless data_tar
      case data_tar
      when /\.gz\z/  then safe_system "tar", "-xzf", data_tar
      when /\.xz\z/  then safe_system "tar", "-xJf", data_tar
      when /\.zst\z/ then safe_system "tar", "--zstd", "-xf", data_tar
      else safe_system "tar", "-xf", data_tar
      end
    end

    # 官方 deb 把 Electron 主体放在 /usr/lib/cindy（内含 resources/app.asar）。
    # 整体装进 libexec，bin 软链指向实体，保证 resourcesPath 与二进制同目录。
    libexec.install Dir[pkg/"usr/lib/cindy/*"]
    %w[Cindy chrome_crashpad_handler chrome-sandbox].each do |f|
      chmod 0755, libexec/f if (libexec/f).exist?
    end
    bin.install_symlink libexec/"Cindy" => "cindy"

    # 图标随 deb 装在 hicolor 多尺寸下；linuxbrew share 不在 XDG_DATA_DIRS，
    # desktop 里改用 opt_share 绝对路径，升级后软链自动改指向。
    icons = Dir[pkg/"usr/share/icons/hicolor/*/apps/*"].map { |p| Pathname(p) }
    icons.each do |icon|
      size = icon.dirname.dirname.basename
      (share/"icons/hicolor"/size/"apps").install icon
    end
    largest = icons.max_by { |p| (p.dirname.dirname.basename.to_s[/\d+/] || "0").to_i }
    # 实际 deb 未在 /usr/share/icons 放图标（图标在 libexec/resources/icon.png, 512x512）。
    # 为 hicolor 无图标时回退到内置图标，保证 desktop 的 Icon= 能解析。
    if icons.empty? && (fb = libexec/"resources/icon.png").exist?
      dst_icon = share/"icons/hicolor/512x512/apps/cindy.png"
      dst_icon.dirname.mkpath
      FileUtils.cp(fb, dst_icon)
      largest = dst_icon
    end

    desktops = Dir[pkg/"usr/share/applications/*.desktop"].map { |p| Pathname(p) }
    if (desktop = desktops.first)
      (share/"applications").install desktop
      dst = share/"applications"/desktop.basename
      body = dst.read
      body.sub!(/^Exec=.*$/, "Exec=#{opt_bin}/cindy %U")
      body.sub!(/^TryExec=.*$/, "TryExec=#{opt_bin}/cindy")
      if largest
        size = largest.dirname.dirname.basename
        body.sub!(/^Icon=.*$/, "Icon=#{opt_share}/icons/hicolor/#{size}/apps/#{largest.basename}")
      end
      File.write(dst, body)
    end
  end

  def caveats
    <<~EOS
      Cindy 是 Electron 桌面应用，需系统提供 libgtk-3、libnss3、libsecret、
      libnotify 等运行库（deb 的 Depends 列出的那批，由 apt 自行安装）。

      启动图形界面：
        cindy

      本包为大陆版（cn 构建，来自 https://cindy.cn/）；国际版需改用 global 构建。

      Ubuntu 23.10+ 限制非特权 user namespace，Chromium 沙盒可能起不来：
        在 /etc/apparmor.d/brew-chromium 为 brew Cellar 下该应用的
        libexec 二进制写 flags=(unconfined) profile 并含 userns, 规则，
        再执行 sudo apparmor_parser -r /etc/apparmor.d/brew-chromium
      不要用 `cindy --no-sandbox` 绕过，等于关闭安全沙盒。
    EOS
  end

  # 不跑二进制：Electron GUI 在无头 CI 上会挂起，只验证文件布局。
  test do
    assert_path_exists bin/"cindy"
    assert_path_exists libexec/"Cindy"
    assert_path_exists libexec/"resources/app.asar"
  end
end
