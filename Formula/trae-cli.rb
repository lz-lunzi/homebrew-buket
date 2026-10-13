class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.209.1"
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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-macos-aarch64.gz"
      sha256 "16f35e5bf7c5f8aa53783e40eef99c96dd9208227084c2fabd0029cb97b4d813"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-linux-x86_64.gz"
      sha256 "643cf93b876e89ea5c72c87d3448b26690c6b71e45b3a7756b914d2ca53c1405"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-linux-aarch64.gz"
      sha256 "63205dfddf6ae479d0148f7caa10e2487231c442da2d1db44e5388f08923d00b"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-code-mode-host-macos-aarch64.gz"
        sha256 "a86717bde72029e4a1d426a89f3d62edaf47a60835e50a2fbdef141c4d85f328"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-code-mode-host-linux-x86_64.gz"
        sha256 "493c137bf1ec909aa565e4e8e534d694edf3d9b388449019fbe7e3ab189d6765"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.209.1/traex-code-mode-host-linux-aarch64.gz"
        sha256 "793f466a73dad7b95c233b56ece3b9afc885a7a3318b8e6127bf00aa02f59241"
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
