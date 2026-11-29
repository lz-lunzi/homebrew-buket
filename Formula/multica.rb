class Multica < Formula
  desc "Desktop app for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 AppImage；
  # arm64 在 on_linux on_arm 中 override。上游 checksums.txt 不含 desktop，sha256 取自
  # GitHub API assets digest 字段。
  url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-desktop-0.13.0-linux-x86_64.AppImage"
  sha256 "9cedbffeabe0d7e8dfc6bf40d0388992f5e33021c5de8e35491a9163dc736961"

  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.13.0/multica-desktop-0.13.0-linux-arm64.AppImage"
      sha256 "4971ff4ad28bd534694f2d5c83366f46b6cbba242c8f6a2f414486cc3fbdaf6f"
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
