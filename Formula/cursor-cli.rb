class CursorCli < Formula
  desc "Command-line agent for Cursor"
  homepage "https://cursor.com/"
  version "2026.12.10-878bda3"
  license :cannot_represent

  # 顶层 url/sha256 仅为 tap 解析及 brew readall 模拟 macOS x86_64 提供占位；
  # 实际下载由下方 on_macos / on_linux 各块按平台覆盖。值取自官方 on_linux/on_intel。
  url "https://downloads.cursor.com/lab/2026.12.10-878bda3/linux/x64/agent-cli-package.tar.gz"
  sha256 "e825944a69de0fdc769255a6eecd45c59f803b079019113eb8c2384b9ea2fa5b"

  # The official install script pins the lab version inside its download URL.
  # The unix payload is a self-contained Node bundle (dist-package/: a
  # `cursor-agent` launcher, `node`, index.js and native helpers).
  INSTALL_SCRIPT_URL = "https://cursor.com/install".freeze

  livecheck do
    url INSTALL_SCRIPT_URL
    regex(%r{downloads\.cursor\.com/lab/([\w.-]+)/}i)
  end

  # 官方仅分发预编译包；Mac 只列 arm64（本仓库用户均为 M 系列芯片，
  # Intel Mac 与官方 cask 重复，交由 homebrew/cask/cursor-cli）。
  on_macos do
    on_arm do
      url "https://downloads.cursor.com/lab/2026.12.10-878bda3/darwin/arm64/agent-cli-package.tar.gz"
      sha256 "e0adaaa0b6b3779036f1350f0de76e4944fe7297b809581df3779ac418476bc9"
    end
  end

  on_linux do
    on_intel do
      url "https://downloads.cursor.com/lab/2026.12.10-878bda3/linux/x64/agent-cli-package.tar.gz"
      sha256 "e825944a69de0fdc769255a6eecd45c59f803b079019113eb8c2384b9ea2fa5b"
    end

    on_arm do
      url "https://downloads.cursor.com/lab/2026.12.10-878bda3/linux/arm64/agent-cli-package.tar.gz"
      sha256 "7bbcc2c2a3841e71bcab95ea8f209a9ab2b6fd3d6058ec108205b2266eac4e21"
    end
  end

  def install
    # The archive roots everything in `dist-package/`; Homebrew strips that
    # single top-level directory, so the payload (a `cursor-agent` bash
    # launcher, the bundled `node`, index.js and helpers) lands directly in
    # the buildpath. The launcher resolves its own directory and execs
    # `node index.js`, so install the whole payload into libexec.
    libexec.install Dir["*"]

    # Homebrew's download cache can carry a quarantine attribute over from the
    # homebrew/cask with the same URL. Gatekeeper then evaluates the bundled
    # Developer-ID-signed `node` on first exec, which stalls for minutes
    # (online notarization check) before the exec is killed. Formula downloads
    # are not quarantined, so drop the inherited attribute.
    system "xattr", "-dr", "com.apple.quarantine", libexec if OS.mac?

    # The payload ships tree-sitter prebuilds for every platform; keep only the
    # native one (brew audit rejects cross-arch binaries in the prefix).
    native = if OS.mac?
      Hardware::CPU.arm? ? "darwin-arm64" : "darwin-x64"
    else
      Hardware::CPU.arm? ? "linux-arm64" : "linux-x64"
    end
    cross_arch = (libexec/"node_modules").glob("*/prebuilds/*")
    cross_arch.reject! { |p| p.directory? && p.basename.to_s == native }
    cross_arch.each(&:rmtree)

    bin.install_symlink libexec/"cursor-agent" => "cursor-agent"
    # `agent` is the primary command name used by the official installer/docs.
    bin.install_symlink libexec/"cursor-agent" => "agent"
  end

  def caveats
    <<~EOS
      Cursor CLI (Cursor Agent) — command-line agent for Cursor.

      Commands (same binary):
        agent                  # primary name, as in the official installer
        cursor-agent           # legacy name

      Get started:
        agent                  # interactive session
        agent -p "prompt"      # non-interactive / CI mode

      Data & config (untouched by uninstall):
        ~/.config/cursor-agent            # settings, credentials
        ~/.local/share/cursor-agent       # sessions, versions
        ~/.cache/cursor-agent             # Node compile cache (macOS: ~/Library/Caches/...)

      Credential storage uses the macOS login keychain by default; set
      AGENT_CLI_CREDENTIAL_STORE=file to store them in ~/.config/cursor-agent.

      This tap ships macOS arm64 + Linux x86_64/arm64 builds. Apple Intel Macs
      are covered upstream: brew install --cask cursor-cli
    EOS
  end

  test do
    # The launcher probes the system CA / login keychain before starting; the
    # file-based credential store keeps `--version` hermetic in sandboxes.
    ENV["AGENT_CLI_CREDENTIAL_STORE"] = "file"
    assert_match version.to_s, shell_output("#{bin}/cursor-agent --version")
  end
end
