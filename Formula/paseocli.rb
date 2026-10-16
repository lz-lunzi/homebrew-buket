class Paseocli < Formula
  desc "Orchestrate multiple coding agents from desktop and mobile"
  homepage "https://paseo.sh"
  url "https://registry.npmjs.org/@getpaseo/cli/-/cli-0.11.4.tgz"
  sha256 "f8d1f072a124d979f1df76a2185650c876e821d4872cc653d715ed478664824d"
  license "AGPL-3.0-or-later"

  livecheck do
    url "https://registry.npmjs.org/@getpaseo/cli/-/cli-0.11.4.tgz"
    regex(/"version"\s*:\s*"(\d+(?:\.\d+)+)"/i)
  end

  depends_on "node"

  # 上游发布顺序混乱（client/protocol 比 cli 早 ~2 分钟），npm 的 date-hint 会把
  # 同版本的依赖排除掉（ETARGET）。用固定 --before 绕过；升级时同步改到发布日当天
  def install
    system "npm", "install", *std_npm_args, "--before", "2026-10-15T19:00:00Z"
    bin.install_symlink libexec.glob("bin/*")
  end

  def caveats
    <<~EOS
      Paseo - Orchestrate multiple coding agents from desktop and mobile.

      Start the server:
        paseo

      Run an agent:
        paseo run --provider claude/opus-4.6 "implement user authentication"

      List running agents:
        paseo ls

      Attach to an agent:
        paseo attach <agent-id>

      Send task to an agent:
        paseo send <agent-id> "also add tests"

      Docs: https://paseo.sh
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/paseo --version")
  end
end
