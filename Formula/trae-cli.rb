class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.211.1"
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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-macos-aarch64.gz"
      sha256 "a6f871b43ccbddc4b3e365d7864f8993d62a7c2cf4a5797f70b0d14f938b6f64"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-linux-x86_64.gz"
      sha256 "37d8b1f637f8e6fdd0ceb515491f5baa7441f0cf1e2f183f50bc926dea540c21"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-linux-aarch64.gz"
      sha256 "a9323ec230b8b8dad4f4db7900d4262aaacec84c2f7baf41173270722491fbc3"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-code-mode-host-macos-aarch64.gz"
        sha256 "b5d41e133cbe7ea44b5edfef040d787ca2a5f054ff4e2dc82d23f44c501e85e5"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-code-mode-host-linux-x86_64.gz"
        sha256 "4f911a609002ce7e395d7bd094533ba2c9bbfbcd83b4ac007654bc41afdcaad7"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.211.1/traex-code-mode-host-linux-aarch64.gz"
        sha256 "256b2bcd4f2cb6aab8afdaf065d8d1c4a24c7f386713b3a86942d3b6142296c8"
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
