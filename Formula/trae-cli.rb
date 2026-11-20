class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.216.0"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-linux-x86_64.gz"
  sha256 "764aca247f10b5c0f3f1046bacbf1d6bf7864ef046805df866af39f2e634588c"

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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-macos-aarch64.gz"
      sha256 "f5465293ed7e97c5b1da7fc3fd142cec090574805c4b4093a17dc05d3e747816"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.215.0/traex-linux-x86_64.gz"
      sha256 "dbd52742922c64b67ea235b160016ea56560f6e3535967e82ea3f32a39a98ec9"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-linux-aarch64.gz"
      sha256 "6aa3ce06b8034d7d6c4ea47320e297ff767640f20c6c8a333a39e1168418feed"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-code-mode-host-macos-aarch64.gz"
        sha256 "3287d5b5807d721ac23945aafa3a8cf0b02b3b3ccbd648bcd5b7bf82dc1b857d"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-code-mode-host-linux-x86_64.gz"
        sha256 "b7c82340512d7f22b89df1c4012d8deec938293da9d9d653cac7b6211fc1befb"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.216.0/traex-code-mode-host-linux-aarch64.gz"
        sha256 "868748fe5b71cb41be7ade9eff6d10fb866743ef0b1cd06c66545f594a542206"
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
