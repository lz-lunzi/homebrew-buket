class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.218.0"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-linux-x86_64.gz"
  sha256 "02d6b12e283f6c951adf77aca019837d814af1ae79c8bd08abae9308d5875194"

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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-macos-aarch64.gz"
      sha256 "1035121a5f22c42ee0849abab21c0421021f1be13c0624865d168e65b9b88ae1"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.215.0/traex-linux-x86_64.gz"
      sha256 "dbd52742922c64b67ea235b160016ea56560f6e3535967e82ea3f32a39a98ec9"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-linux-aarch64.gz"
      sha256 "0f30e874c9f2923600f0daebaf43b7e45c8eae20d1af785c0b8cfaa4194fccaf"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-code-mode-host-macos-aarch64.gz"
        sha256 "81f0c18e6ce8e9617c11536924d3fe313149c8c27470780b9198a0443a4e0088"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-code-mode-host-linux-x86_64.gz"
        sha256 "5e10fe2f37abdaa13430323e032b10fc9f7085d8d96a0f22f8b5446fea12adaa"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.218.0/traex-code-mode-host-linux-aarch64.gz"
        sha256 "68d01d9c062be4b284bd603e792f9ba1762e2b4f061c47c93d0f8e0f934843ca"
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
