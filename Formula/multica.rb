class Multica < Formula
  desc "Desktop app for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"

  # Linux-only。顶层 url/sha256 必须存在（tap 解析要求），指向 linux-x64 AppImage；
  # arm64 在 on_linux on_arm 中 override。上游 checksums.txt 不含 desktop，sha256 取自
  # GitHub API assets digest 字段。
  url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-desktop-0.14.2-linux-x86_64.AppImage"
  sha256 "edcfcd335240776f87f1be8595bebab917562aeb8b6113636e579d9772757850"

  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.14.2/multica-desktop-0.14.2-linux-arm64.AppImage"
      sha256 "d2ae792cdba658339e04df8adeae7c3b95d53bde00ae8875ff56b6a75da97ea6"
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
