class Mirasim < Formula
  desc "Multiplayer AI agent workspace (AgentSpace) for team collaboration"
  homepage "https://mirasim.ai/"
  version "0.0.846"

  livecheck do
    url :stable
    regex(/Mirasim[._-]v?(\d+(?:\.\d+)+)[._-]linux[._-]x86_64\.AppImage/i)
  end

  # 官方下载页与 CDN 均不提供校验值，按 AGENTS 不本地下载算哈希，用 :no_check。
  # mac 侧由 Casks/mirasim.rb 接管，formula 仅为通过 readall 提供占位 URL。
  on_macos do
    url "https://cdn-assets.mirasim.ai/mirasim/releases/v#{version}/Mirasim-#{version}-arm64.dmg"
    sha256 :no_check
  end

  on_linux do
    url "https://cdn-assets.mirasim.ai/mirasim/releases/v#{version}/Mirasim-#{version}-linux-x86_64.AppImage"
    sha256 :no_check
  end

  def install
    # AppImage 安装期解包一次，运行免 FUSE。
    libexec.mkdir
    appimage = Pathname(Dir.glob("Mirasim-*-linux-x86_64.AppImage").first).expand_path
    chmod "+x", appimage
    system appimage, "--appimage-extract"
    libexec.install "squashfs-root" => "mirasim"

    inreplace libexec/"mirasim/AppRun",
      'if [ -z "$APPDIR" ] ; then',
      'unset APPDIR APPIMAGE ARGV0 APPIMAGE_EXTRACT_AND_RUN\nif [ -z "$APPDIR" ] ; then'
    chmod 0755, libexec/"mirasim/AppRun"

    bin.install_symlink libexec/"mirasim/AppRun" => "mirasim"

    desktop = Dir.glob(libexec/"mirasim/*.desktop").first
    unless desktop.nil?
      d = Pathname(desktop)
      inreplace d, "Exec=AppRun %U", "Exec=#{opt_bin}/mirasim %U"
      (share/"applications").install d
    end
  end

  def caveats
    <<~EOS
      Start the app:
        mirasim
    EOS
  end

  test do
    assert_path_exists bin/"mirasim"
  end
end
