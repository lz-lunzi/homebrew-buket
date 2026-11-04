class Hifox < Formula
  desc "AI-native collaboration platform connecting teams with AI Agents"
  homepage "https://hifox.com/"
  url "https://file-assets.hifox.com/download/HiFox-linux-x64-latest.tar.gz"
  version "0.4.489"
  sha256 "3dacdde78227529a30c102038176293b8dcb9b5ff3cb44d560c1d8e04f26b269"
  license :cannot_represent

  # 官方 Linux 仅提供 AppImage / deb / tar.gz，无带版本直链（404），
  # 只能用 latest 固定 URL；版本 bump 由 homebrew/scripts/update_hifox.rb 负责。

  livecheck do
    skip "No public version API; see homebrew/scripts/update_hifox.rb"
  end

  depends_on :linux

  def install
    # brew stage 会剥掉 tar 顶层目录（唯一目录直接 chdir 进去），app 实体即解包根；
    # 整目录平铺进 libexec。
    libexec.install Dir["*"]
    chmod 0755, %w[hifox hifox.sh chrome_crashpad_handler chrome-sandbox].map { |f| libexec/f }.select(&:exist?)

    # hifox.sh 以自身路径定位 APPDIR 并在无 setuid chrome-sandbox 时降级 --no-sandbox，
    # symlink 到 bin 后 readlink -f 仍解析到 libexec 实体，无需 wrapper。
    bin.install_symlink libexec/"hifox.sh" => "hifox"

    icon = libexec/"resources/resources/icon.png"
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
    assert_path_exists libexec/"hifox.sh"
    assert_path_exists bin/"hifox"
  end
end
