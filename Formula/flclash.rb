class Flclash < Formula
  desc "Multi-platform proxy client based on ClashMeta (Linux AppImage)"
  homepage "https://github.com/chen08209/FlClash"
  license "GPL-3.0-only"
  version "0.8.99"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  # 默认 x86_64；ARM Linux 在下方 on_linux 块中覆盖
  # （顶层必须存在 url，否则 tap 在 macOS 上 readall 校验失败）
  url "https://github.com/chen08209/FlClash/releases/download/v0.8.99/FlClash-0.8.99-linux-amd64.AppImage"
  sha256 "1c41d0e32c8d1fab4d6d10319574c0f38230a9dcbec125c0b5efa962de28e84a"

  on_linux do
    on_arm do
      url "https://github.com/chen08209/FlClash/releases/download/v0.8.99/FlClash-0.8.99-linux-arm64.AppImage"
      sha256 "529c6b26fbe075e79983aff46321df917919534c6dbba679c671df9942f366a3"
    end
  end

  def install
    # AppImage 运行依赖 FUSE；APPIMAGE_EXTRACT_AND_RUN=1 让无 libfuse
    # 的环境（容器 / CI）也能直接运行。
    libexec.install Dir.glob("FlClash-linux*.AppImage").first => "flclash.AppImage"
    (bin/"flclash").write_env_script libexec/"flclash.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"
  end

  def caveats
    <<~EOS
      FlClash 是 ClashMeta 内核的多平台代理客户端，Linux 下以 AppImage 运行。

      启动图形界面：
        flclash

      如需桌面菜单项，可自行创建 .desktop 文件指向 #{bin}/flclash。
    EOS
  end

  test do
    assert_predicate libexec/"flclash.AppImage", :exist?
  end
end