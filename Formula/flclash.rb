class Flclash < Formula
  desc "Multi-platform proxy client based on ClashMeta (Linux AppImage)"
  homepage "https://github.com/chen08209/FlClash"
  url "https://github.com/chen08209/FlClash/releases/download/v0.9.3/FlClash-0.9.3-linux-amd64.AppImage"
  version "0.9.5"
  sha256 "fe5e7c237f053910ba6c4f22c1af2ceab9736da7e2bdbdd07d0d41b2b2c884e8"
  license "GPL-3.0-only"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  # 默认 x86_64；ARM Linux 在下方 on_linux 块中覆盖
  # （顶层必须存在 url，否则 tap 在 macOS 上 readall 校验失败）

  on_linux do
    on_arm do
      url "https://github.com/concord-net/FlClash/releases/download/v0.9.5/FlClash-0.9.5-linux-arm64.AppImage"
      sha256 "31758bc37bbd4d86b59d7ce7a52b3bf4678a397d77649d25d4ac819f65b6e0be"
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
    assert_path_exists libexec/"flclash.AppImage"
  end
end
