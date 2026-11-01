class Hifox < Formula
  desc "AI-native collaboration platform connecting teams with AI Agents"
  homepage "https://hifox.com/"
  url "https://file-assets.hifox.com/download/HiFox-linux-x64-latest.tar.gz"
  version "0.4.480"
  sha256 "daf5cc209d01fb3687897ba075dc993b95098d3dfc4a9856335a770eab88a000"
  license :cannot_represent

  # 官方 Linux 仅提供 AppImage / deb / tar.gz，无带版本直链（404），
  # 只能用 latest 固定 URL；版本 bump 由 homebrew/scripts/update_hifox.rb 负责。

  livecheck do
    skip "No public version API; see homebrew/scripts/update_hifox.rb"
  end

  depends_on :linux

  def install
    # tar 包根目录为 HiFox-<version>-x64/，解包后整目录进 libexec。
    appdir = Dir.glob("HiFox-*-x64").first
    odie "构建目录中未找到 HiFox-*-x64" unless appdir

    libexec.install appdir => "app"
    chmod 0755, Dir[libexec/"app/*"].select { |f| f.file? && !f.symlink? } & %W[
      #{libexec}/app/hifox #{libexec}/app/hifox.sh #{libexec}/app/chrome_crashpad_handler
    ]

    # hifox.sh 以自身路径定位 APPDIR 并在无 setuid chrome-sandbox 时降级 --no-sandbox，
    # symlink 到 bin 后 readlink -f 仍解析到 libexec 实体，无需 wrapper。
    bin.install_symlink libexec/"app/hifox.sh" => "hifox"

    icon = libexec/"app/resources/resources/icon.png"
    if icon.exist?
      (share/"icons/hicolor/512x512/apps").install icon => "hifox.png"
    end

    # 自写 .desktop（deb 内的 Exec 硬编码 /opt/HiFox/hifox，不适用 brew 布局）。
    (share/"applications/hifox.desktop").write <<~EOS
      [Desktop Entry]
      Name=HiFox
      Exec=#{opt_bin}/hifox %U
      Terminal=false
      Type=Application
      Icon=#{share}/icons/hicolor/512x512/apps/hifox.png
      StartupWMClass=hifox
      MimeType=x-scheme-handler/hifox;
      Comment=AI-native collaboration platform
      Categories=Utility;
    EOS
  end

  def caveats
    <<~EOS
      HiFox 桌面客户端（Linux）。

      启动：
        hifox

      web 端：https://app.hifox.com
    EOS
  end

  test do
    assert_path_exists libexec/"app/hifox.sh"
    assert_path_exists bin/"hifox"
  end
end
