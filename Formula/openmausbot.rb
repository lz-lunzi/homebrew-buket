class Openmausbot < Formula
  desc "Open-source Grok Bot alternative with a virtual machine that bots can use"
  homepage "https://www.mausbot.com/"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  # 官方 latest-mac/linux.yml 只发布 sha512，formula 不支持，按 AGENTS 用 :no_check。
  # macOS 安装走 Casks/openmausbot.rb（dmg），formula 的 mac 条目仅满足 readall 全平台解析。
  on_macos do
    on_arm do
      url "https://github.com/milind-soni/OpenMausBot/releases/download/v0.1.219/OpenMausBot-0.1.219-arm64.dmg"
      sha256 "abb3e699fb3c2defb2b278bac0880d6f66965ff1ccff946fc271bea982fb4846"
    end
    on_intel do
      url "https://github.com/milind-soni/OpenMausBot/releases/download/v0.1.219/OpenMausBot-0.1.219-x64.dmg"
      sha256 "5553bafb9c26db3f76ffc0636be9cfb1eaf1fe65ac87f35bfd74d1ca141128c1"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/milind-soni/OpenMausBot/releases/download/v0.1.219/OpenMausBot-0.1.219-x86_64.AppImage"
      sha256 "01d262b40a4077e1d08eecd222f20e966d825b7ca40cabd0066de9558e798365"
    end
    on_intel do
      url "https://github.com/milind-soni/OpenMausBot/releases/download/v#{version}/OpenMausBot-#{version}-x86_64.AppImage"
      sha256 :no_check
    end
  end

  def install
    return unless OS.linux?

    # AppImage 安装期解包一次，运行免 FUSE。
    libexec.mkdir
    appimage = Pathname(Dir.glob("OpenMausBot-*.x86_64.AppImage").first).expand_path
    chmod "+x", appimage
    system appimage, "--appimage-extract"
    libexec.install "squashfs-root" => "openmausbot"

    inreplace libexec/"openmausbot/AppRun",
      "if [ -z \"$APPDIR\" ] ;",
      "unset APPDIR APPIMAGE ARGV0 APPIMAGE_EXTRACT_AND_RUN\nif [ -z \"$APPDIR\" ] ;"
    chmod 0755, libexec/"openmausbot/AppRun"

    bin.install_symlink libexec/"openmausbot/AppRun" => "openmausbot"

    desktop = Dir.glob(libexec/"openmausbot/*.desktop").first
    unless desktop.nil?
      d = Pathname(desktop)
      inreplace d, "Exec=AppRun %U", "Exec=#{opt_bin}/openmausbot %U"
      (share/"applications").install d
    end
  end

  def caveats
    <<~EOS
      Start the app:
        openmausbot

      macOS: install via the cask instead:
        brew install --cask lz-lunzi/buket/openmausbot
    EOS
  end

  test do
    assert_path_exists bin/"openmausbot" if OS.linux?
  end
end
