class DockerEngine < Formula
  desc "官方静态二进制 Docker Engine（dockerd、docker CLI、containerd、runc）"
  homepage "https://docs.docker.com/engine/install/binaries/"
  url "https://download.docker.com/linux/static/stable/x86_64/docker-29.9.1.tgz"
  version "29.10.1"
  sha256 "c158ecc55adb3afb01bbd3539ed3b997d20c26dbdc418080506cc1bf5243ff57"
  license "Apache-2.0"

  livecheck do
    url "https://download.docker.com/linux/static/stable/x86_64/"
    regex(/docker[._-]v?(\d+(?:\.\d+)+)\.t/i)
  end

  deprecate! date: "2026-10-13", because: "moved to homebrew/core", replacement_formula: "docker-engine"
  disable! date: "2027-10-13", because: "moved to homebrew/core", replacement_formula: "docker-engine"

  depends_on :linux

  # 默认 x86_64；ARM Linux 在下方 on_linux 块中覆盖
  # （顶层必须存在 url，否则 tap 在 macOS 上 readall 校验失败）

  on_linux do
    on_arm do
      url "https://download.docker.com/linux/static/stable/aarch64/docker-29.10.1.tgz"
      sha256 "a38c8a9ef6d17bce07499bfd3a3688542274769dc3b4f75c06ea2705fe65053e"
    end
  end

  def install
    # 官方静态包结构为 docker/ 目录：dockerd、docker、containerd、runc、
    # containerd-shim-runc-v2、docker-init、docker-proxy、ctr。
    # tgz 只含一个顶层目录，Homebrew stage 会把 cwd 切入其中，
    # 二进制直接位于 cwd，故两种布局都兼容
    bins = Dir["docker/*"]
    bins = Dir["*"] if bins.empty?
    bin.install bins
  end

  def caveats
    <<~EOS
      Docker Engine 静态二进制安装（https://docs.docker.com/engine/install/binaries/）。

      启动 daemon（需要 root，宿主机需具备 iptables 与 cgroups）:
        sudo dockerd --data-root #{var}/docker

      开机自启建议用 systemd 单元，ExecStart 指向 #{bin}/dockerd。
      docker CLI 插件（compose/buildx）不在静态包内，如需请另行安装。
    EOS
  end

  test do
    assert_match "Docker version", shell_output("#{bin}/docker --version")
    assert_match "Docker version", shell_output("#{bin}/dockerd --version")
  end
end
