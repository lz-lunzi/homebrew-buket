class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.214.1"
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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-macos-aarch64.gz"
      sha256 "9c9681aecdd8fbd9cb493b588aa618bc0b5ccabd3167dbd34676b3a5ab6c659f"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-linux-x86_64.gz"
      sha256 "0a8ea02e0445c95a36718c54d41749e3ab32f0a71366ed615a3a0cdce0141191"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-linux-aarch64.gz"
      sha256 "3770fe6eb6ad6c87edf061b5accc6955fd45c1296430a77afd5ab206d90775ab"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-code-mode-host-macos-aarch64.gz"
        sha256 "e595540e744fc515b6280d2f6225a27a5c8470951a9c1acc3bb8ee882352c938"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-code-mode-host-linux-x86_64.gz"
        sha256 "c013c637ae6b92494e1dcb7c47c41fc26f10b2bcf8f38f42fe41515fd20104a6"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.214.1/traex-code-mode-host-linux-aarch64.gz"
        sha256 "2df3c2262c29b692a5c0da9eac4ccf653efe07af1b95ed33fc7f654e2098dbd7"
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
