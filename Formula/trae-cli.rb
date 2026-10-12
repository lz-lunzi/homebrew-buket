class TraeCli < Formula
  desc "AI-powered coding assistant for terminal"
  homepage "https://trae.cn"
  license "MIT"
  version "0.121.3"

  livecheck do
    url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/trae-cli_latest_version.txt"
    regex(/v?(\d+(?:\.\d+)+)/i)
  end

  on_macos do
    # 官方仅提供 darwin-arm64 构建
      depends_on arch: :arm
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/trae-cli_0.121.3_darwin_arm64.tar.gz"
    sha256 "30fd43892949dba6d1bff5fb464c8ec3a936b61cb97ed5a9d5af3a97b6e3f3f8"
  end

  on_linux do
    # 官方仅提供 linux-amd64 构建
      depends_on arch: :x86_64
      url "https://lf-cdn.trae.com.cn/obj/trae-com-cn/trae-cli/trae-cli_0.121.3_linux_amd64.tar.gz"
    sha256 "87251d035f6b182adeecff7b5a5cca5ea729c3ef10c264c2561ac84b5c935126"
  end

  def install
    bin.install "trae-cli"
    bin.install_symlink bin/"trae-cli" => "traecli"
    bin.install_symlink bin/"trae-cli" => "trae-agent"
    bin.install_symlink bin/"trae-cli" => "ta"
  end

  def caveats
    <<~EOS
      Trae CLI - AI-powered coding assistant for terminal.

      Available commands:
        trae-cli     - Main command
        traecli      - Alias
        trae-agent   - Alias
        ta           - Short alias

      Get started:
        trae-cli --help

      Visit https://trae.cn for more information.
    EOS
  end

  test do
    assert_match "trae-cli", shell_output("#{bin}/trae-cli --version")
  end
end
