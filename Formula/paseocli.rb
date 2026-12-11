class Paseocli < Formula
  desc "Orchestrate multiple coding agents from desktop and mobile"
  homepage "https://paseo.sh"
  url "https://registry.npmjs.org/@getpaseo/cli/-/cli-0.21.0.tgz"
  sha256 "8e7d5ed840be7cdbfeb7f973eca9c80c4728023d8da6bdabe11d531805b2caf3"
  license "AGPL-3.0-or-later"

  livecheck do
    url :stable
    regex(/"version"\s*:\s*"(\d+(?:\.\d+)+)"/i)
  end

  depends_on "node"

  # 上游发布顺序混乱（client/protocol 比 cli 早 ~2 分钟），npm 的 date-hint 会把
  # 同版本的依赖排除掉（ETARGET）。用固定 --before 绕过；升级时同步改到发布日当天
  def install
    system "npm", "install", *std_npm_args, "--before", "2026-11-27T03:00:00Z"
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
