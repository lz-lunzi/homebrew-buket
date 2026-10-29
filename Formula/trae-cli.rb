class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.212.1"
  license :cannot_represent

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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-macos-aarch64.gz"
      sha256 "396052a5f0de907254fa490251f5be7d0b2a7d9707337d41639a585f824f3119"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-linux-x86_64.gz"
      sha256 "87e21474a3833404cc6a3a29621794f8c1fd9c00f00b9798d0bb56676da95b70"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-linux-aarch64.gz"
      sha256 "9eea6712596062e36ab657745ce357c9568d126d30877bf00c25c8a9b7fe4a05"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-code-mode-host-macos-aarch64.gz"
        sha256 "c376c38b1e565aea75f646f0986e79f744a44115766187e693784802cba43ed4"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-code-mode-host-linux-x86_64.gz"
        sha256 "deaf70a1d9d3ccafad28c37f347e7c05b91d5ff8f0f2489d78264ff0cdd049ab"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.212.1/traex-code-mode-host-linux-aarch64.gz"
        sha256 "0f739196e5f56a926989c8b0ed22b0289f045de910d368188712f92aba07ed5a"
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
