class Multica < Formula
  desc "Desktop app for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 AppImage；
  # arm64 在 on_linux on_arm 中 override。上游 checksums.txt 不含 desktop，sha256 取自
  # GitHub API assets digest 字段。
  url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-desktop-0.14.0-linux-x86_64.AppImage"
  sha256 "ef37bab4b60d705ea174ccb63d822348c090ca8c038d052bece1335838792cb6"

  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.0/multica-desktop-0.14.0-linux-arm64.AppImage"
      sha256 "430fd27565bc35e8363d73a3eb9bcb2f97b24998ac9cb2b0a9d00806ca0559b8"
    end
  end

  def install
    # AppImages need FUSE at runtime; extract-and-run works everywhere
    # (containers, systems without libfuse) at a small startup cost.
    libexec.install Dir["multica-desktop-*.AppImage"].first => "multica.AppImage"
    (bin/"multica").write_env_script libexec/"multica.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"
  end

  def caveats
    <<~EOS
      Multica — desktop app (Linux). CLI lives in the separate `multica-cli` formula.

      Start the app:
        multica
    EOS
  end

  test do
    assert_path_exists libexec/"multica.AppImage"
  end
end
