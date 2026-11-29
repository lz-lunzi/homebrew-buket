class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.217.0"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-linux-x86_64.gz"
  sha256 "974c0b7aa81dd48fb3572dba5ad5412d13284227cf8ded5ad60b5ca3d3a398e9"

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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-macos-aarch64.gz"
      sha256 "55ef672820c39bb3855cd9d970ce90135b2b42185204d40f13e86e1cc6a46072"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.215.0/traex-linux-x86_64.gz"
      sha256 "dbd52742922c64b67ea235b160016ea56560f6e3535967e82ea3f32a39a98ec9"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-linux-aarch64.gz"
      sha256 "08d66c7009fc509ea299198afea212d93571f11e59362cf336a9717f6108b06b"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-code-mode-host-macos-aarch64.gz"
        sha256 "7428c68850e203cbc407737e736d83d86738aafc9fe8a7ff4d25a33f26b4a8cc"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-code-mode-host-linux-x86_64.gz"
        sha256 "526a5fc287988750379b22a18963d8c21157670927cfa2c485c4aeeaa1f6327a"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.217.0/traex-code-mode-host-linux-aarch64.gz"
        sha256 "56e28da2953c67a544922e149ac6243d10e07b4d844c051d38d048428e62028e"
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
