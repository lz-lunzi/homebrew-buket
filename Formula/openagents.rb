class Openagents < Formula
  desc "Desktop launcher for connecting local AI agents to a shared workspace"
  homepage "https://openagents.org/"
  url "https://github.com/openagents-org/openagents/releases/download/launcher-v1.1.12/OpenAgents-1.1.12-linux-x86_64.AppImage"
  version "1.1.12"
  sha256 "69e26efdf27c3182740e0f24a7f18e67a56eb742b8ee5d4ef76198b918be3197"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
    regex(/launcher-v(\d+(?:\.\d+)+)/i)
  end

  # 官方 Linux 只发 x86_64 / arm64 的 deb 与 AppImage；本机 Linux 策略只覆盖
  # x86_64（见 AGENTS.md），arm64 构建暂不纳入。
  depends_on arch: :x86_64
  depends_on :linux

  def install
    # FUSE 未必可用（容器尤其常见）；让 AppImage 运行时自行解包，安装期不触碰
    # 内部文件，也不需要预知 .desktop / icon 的具体名字（同 github-store）。
    libexec.install "OpenAgents-#{version}-linux-x86_64.AppImage" => "openagents.AppImage"
    chmod 0755, libexec/"openagents.AppImage"
    (bin/"openagents").write_env_script libexec/"openagents.AppImage",
                                        APPIMAGE_EXTRACT_AND_RUN: "1"
  end

  def caveats
    <<~EOS
      OpenAgents Launcher — 桌面应用，启动：
        openagents

      无头服务器 / 终端连接设备请用官方 agn CLI：
        curl -fsSL https://openagents.org/install.sh | bash
        https://openagents.org/connect/remote

      CLI 与 agent runtime 的数据统一落在 ~/.openagents。
    EOS
  end

  test do
    assert_path_exists libexec/"openagents.AppImage"
  end
end
