class Multica < Formula
  desc "Desktop app for the Multica local agent runtime and management platform"
  homepage "https://github.com/multica-ai/multica"
  version "0.6.3"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-desktop-0.6.3-linux-arm64.deb"
      sha256 "f3febe2584d6666890a05b6334e65f2a761043b2ea4ccbdee350f763944b7a89"
    end
    on_intel do
      url "https://github.com/multica-ai/multica/releases/download/v0.6.3/multica-desktop-0.6.3-linux-x86_64.rpm"
      sha256 "d7143b0299d95389fdd31db02e72b6fc7a08fb3516f0747aec9866a64bb87fdd"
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
