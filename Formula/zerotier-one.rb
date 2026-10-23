class ZerotierOne < Formula
  desc "Smart programmable Ethernet switch for planet Earth"
  homepage "https://www.zerotier.com/"
  url "https://download.zerotier.com/RELEASES/1.16.2/dist/debian/bookworm/zerotier-one_1.16.2_amd64.deb"
  version "1.16.2"
  sha256 "f8927407ab99f8ac93e2ceb177f414912c24d6ca158fd65d333e7c68f0355376"
  license :cannot_represent

  livecheck do
    url :stable
    regex(%r{/RELEASES/(\d+(?:\.\d+)+)/}i)
    strategy :page_match
  end

  depends_on :linux

  # 官方 Linux 仅通过 deb/rpm 分发；顶层给 amd64，ARM 在 on_linux/on_arm 中覆盖。
  on_linux do
    on_arm do
      url "https://download.zerotier.com/RELEASES/1.16.2/dist/debian/bookworm/zerotier-one_1.16.2_arm64.deb"
      sha256 "f301d9dac63fad57e8efe90d1221e740ece7e2c70ebda1684915fd7cb00cdc54"
    end
  end

  def install
    # Homebrew 无 .deb 解包支持，手动 ar + tar 解出（同 vscode）。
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

    sbin.install pkg/"usr/sbin/zerotier-one"
    sbin.install_symlink "zerotier-one" => "zerotier-cli"
    sbin.install_symlink "zerotier-one" => "zerotier-idtool"

    man1.install pkg/"usr/share/man/man1/zerotier-cli.1.gz"
    man1.install pkg/"usr/share/man/man1/zerotier-idtool.1.gz"
    man8.install pkg/"usr/share/man/man8/zerotier-one.8.gz"
  end

  def caveats
    <<~EOS
      ZeroTier 守护进程需要 root 权限与 TUN 设备才能加入网络，Homebrew 不会自动注册系统服务。

      临时前台运行：
        sudo #{opt_sbin}/zerotier-one -d

      用 systemd 常驻（需 root，路径按本机 prefix 调整）：
        sudo tee /etc/systemd/system/zerotier-one.service >/dev/null <<'UNIT'
        [Unit]
        Description=ZeroTier One
        After=network-online.target
        [Service]
        ExecStart=#{opt_sbin}/zerotier-one -d
        Restart=always
        [Install]
        WantedBy=multi-user.target
        UNIT
        sudo systemctl daemon-reload && sudo systemctl enable --now zerotier-one
    EOS
  end

  test do
    assert_path_exists sbin/"zerotier-one"
  end
end
