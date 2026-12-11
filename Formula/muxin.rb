class Muxin < Formula
  desc "All your machines in one app, for you and your AI agents (Linux AppImage)"
  homepage "https://muxin.dev/"
  url "https://github.com/LumaryLabsLLC/muxin/releases/download/v0.6.0/Muxin-0.6.0-linux-x86_64.AppImage"
  version "0.20.3"
  sha256 "10675923d71c797616e1cab41c63efc0a3a5a906ea56c8f44b720c6eb07c6697"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux

  on_linux do
    on_arm do
      url "https://github.com/LumaryLabsLLC/muxin/releases/download/v0.20.3/Muxin-0.20.3-linux-aarch64.AppImage"
      sha256 "88aba5ad2bed35d96af62a5714866e75066a4c3c984261f9e745f929db549490"
    end
  end

  def install
    # AppImages need FUSE at runtime; extract-and-run works everywhere
    # (containers, systems without libfuse) at a small startup cost.
    libexec.install Dir.glob("Muxin-*.AppImage").first => "muxin.AppImage"
    (bin/"muxin").write_env_script libexec/"muxin.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"
    bin.install_symlink bin/"muxin" => "muxen"

    # Pull the packaged desktop entry and icon out so the app appears in
    # application launchers. The AppImage keeps its agents beside the binary.
    ENV["APPIMAGE_EXTRACT_AND_RUN"] = "1"
    chmod "+x", libexec/"muxin.AppImage"
    system libexec/"muxin.AppImage", "--appimage-extract", "muxin.desktop"
    desktop = Pathname(Dir.pwd)/"squashfs-root/muxin.desktop"
    inreplace desktop, "Exec=muxin %u", "Exec=#{opt_bin}/muxin %u"
    inreplace desktop, "Icon=muxin", "Icon=#{opt_share}/icons/hicolor/512x512/apps/muxin.png"
    (share/"applications").install desktop
    rm_r "squashfs-root"

    system libexec/"muxin.AppImage", "--appimage-extract", "usr/share/icons/hicolor/512x512/apps/muxin.png"
    (share/"icons/hicolor/512x512/apps").install "squashfs-root/usr/share/icons/hicolor/512x512/apps/muxin.png"
    rm_r "squashfs-root"
  end

  def caveats
    <<~EOS
      Muxin — all your machines in one app (Linux).

      Start the app:
        muxin

      Headless CLI and MCP server:
        muxin --help

      The app installs its per-machine agent under ~/.muxen on first run.
    EOS
  end

  test do
    assert_match "muxin", shell_output("#{bin}/muxin --version")
  end
end
