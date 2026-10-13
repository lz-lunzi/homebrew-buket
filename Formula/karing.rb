class Karing < Formula
  desc "Proxy client supporting clash/sing-box routing rules (Linux AppImage)"
  homepage "https://github.com/KaringX/karing"
  version "1.2.25.2802"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  # 上游 Linux 仅发布 amd64 AppImage（无 arm64），故不加 on_arm 覆盖。
  url "https://github.com/KaringX/karing/releases/download/v#{version}/karing_#{version}_linux_amd64.AppImage"
  sha256 "4cc0d6426f11d9cdf885aa970ac4a9a8d4924240344a13de951b4a9cc5462b90"

  def install
    # AppImage 运行依赖 FUSE；APPIMAGE_EXTRACT_AND_RUN=1 让无 libfuse
    # 的环境（容器 / CI）也能直接运行。
    libexec.install Dir.glob("karing_*_linux_*.AppImage").first => "karing.AppImage"
    (bin/"karing").write_env_script libexec/"karing.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"
  end

  def caveats
    <<~EOS
      Karing 是支持 clash/sing-box 路由规则的代理客户端，Linux 下以 AppImage 运行。

      启动图形界面：
        karing

      如需桌面菜单项，可自行创建 .desktop 文件指向 #{bin}/karing。
    EOS
  end

  test do
    assert_predicate libexec/"karing.AppImage", :exist?
  end
end