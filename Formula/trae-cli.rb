class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.221.0"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-linux-x86_64.gz"
  sha256 "96bb2264d6d2112ed05de5cb9c01886bb1ca35cfa757279dfc18fbf989c89ebe"

  # Release manifest: JSON listing every platform artifact and its sha256.
  MANIFEST_URL = "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/public/stable/latest.json".freeze

  livecheck do
    url MANIFEST_URL
    strategy :json do |json|
      json["version"]
    end
  end

  on_macos do
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-macos-aarch64.gz"
      sha256 "4431a0d2a4208ca31460571a9abdffff9a953bc1a007d955eeffbda9d85342c0"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.215.0/traex-linux-x86_64.gz"
      sha256 "dbd52742922c64b67ea235b160016ea56560f6e3535967e82ea3f32a39a98ec9"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-linux-aarch64.gz"
      sha256 "27c927961b5e06b7b595686f36317dc00b0a6a4746f2e892ebf26fce06999570"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-code-mode-host-macos-aarch64.gz"
        sha256 "7e5de9d3e28d28d1301a38ef0ec8474a018cb5b49dc624e11bf0113b0ee7f636"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-code-mode-host-linux-x86_64.gz"
        sha256 "252b3fc74fc4d2a7387b2d986fe2c59f52cd3a1109c1c427981dc28a6ee69509"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.221.0/traex-code-mode-host-linux-aarch64.gz"
        sha256 "215c20747cec347a4c0fa7082df5feeda212b274a98a7eb6c1714ae608f019c0"
      end
    end
  end

  def install
    bin.install Dir["traex-macos-*", "traex-linux-*"].first => "traex"
    resource("code-mode-host").stage do
      bin.install Dir["traex-code-mode-host-*"].first => "traex-code-mode-host"
    end
    %w[trae-cli traecli trae-agent ta].each do |name|
      bin.install_symlink bin/"traex" => name
    end
  end

  def caveats
    <<~EOS
      Trae CLI - AI-powered coding assistant for terminal.

      Available commands:
        traex        - Main command
        trae-cli     - Alias
        traecli      - Alias
        trae-agent   - Alias
        ta           - Short alias

      Get started:
        traex --help

      Visit https://trae.cn for more information.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/traex --version")
  end
end
