class Multica < Formula
  desc "Desktop app for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.6.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-desktop-0.6.2-linux-arm64.AppImage"
      sha256 "16e3ebdc6e550782f962681eff2fa0927dfeca50402373b01f25e7a5bdff86c9"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.2/multica-desktop-0.6.2-linux-x86_64.AppImage"
      sha256 "8cb6097d2dce90d5518f06b68d6c4aec2b38e9edfe0b84533b62b03a5a8f0e3b"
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
