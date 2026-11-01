class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  version "0.213.1"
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
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-macos-aarch64.gz"
      sha256 "98b7501cdb31fa1ae3ea87df57c6716afa573f8b846c0cc0ff6731c3fc5fa485"
    end
  end

  on_linux do
    on_intel do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-linux-x86_64.gz"
      sha256 "877864882cd7130891803ba4eb31b20ce414a8d3422cd3c223bc06f57de53b22"
    end
    on_arm do
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-linux-aarch64.gz"
      sha256 "11446dee616ab217f561c888e9ddb96c7e1194f314dd0274df16626ba7bab544"
    end
  end

  # Code Mode spawns this helper from the same directory as the main binary.
  resource "code-mode-host" do
    on_macos do
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-code-mode-host-macos-aarch64.gz"
        sha256 "6b90e67733b46895da349d47e714bf5e3cc9c0ff61846acc2559a21bf58ec506"
      end
    end

    on_linux do
      on_intel do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-code-mode-host-linux-x86_64.gz"
        sha256 "c927d608c14c39762cccc8d1f7427e5d5dac047acca3907d2e7b5368af2d6353"
      end
      on_arm do
        url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/v2/releases/0.213.1/traex-code-mode-host-linux-aarch64.gz"
        sha256 "bf8ac7a408d6f9fba50935c48154f8589d1a651ae7176ee963ed11701c1193b8"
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
