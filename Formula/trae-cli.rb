class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.219.0"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-linux-x86_64.gz"
  sha256 "f54578846381631c725bac0755f86a2d139c0d6eb444bd9a9b2c3e0365600a51"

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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-macos-aarch64.gz"
      sha256 "d5b1f480a5adada3f2e90afbf9bf44dca5af6e60a56b3fe4d1caf0bc01841a34"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.215.0/traex-linux-x86_64.gz"
      sha256 "dbd52742922c64b67ea235b160016ea56560f6e3535967e82ea3f32a39a98ec9"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-linux-aarch64.gz"
      sha256 "b4eb8d69312d0005229649150603593e1739b9b5ebb8b5781a3b5700ed4217ff"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-code-mode-host-macos-aarch64.gz"
        sha256 "73ed7dacd723948d5445c485b4822650e76d1402047052b104e4fc17da6744ba"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-code-mode-host-linux-x86_64.gz"
        sha256 "d612b114694d80251d78fe8d996924b15bd387e131cb30fac7815319df29b3d1"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.219.0/traex-code-mode-host-linux-aarch64.gz"
        sha256 "7bf6a85fe5a806b818e6fb240685fb5ecc0a437e3e6e41673b55a73ba2f7c176"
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
