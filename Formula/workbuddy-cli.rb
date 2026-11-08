class WorkbuddyCli < Formula
  desc "CLI tool from npm @workbuddy/cli (与腾讯 WorkBuddy 桌面端同名不同物)"
  homepage "https://www.npmjs.com/package/@workbuddy/cli"

  # npm registry 官方元数据只给 dist.integrity(sha512) 与 dist.shasum(sha1)，
  # 没有 sha256；按 AGENTS「校验值获取（禁止下载算哈希）」不本地下载计算，
  # 用 :no_check，完整性以官方 integrity 为准（同 agnes-code 的处理）。
  url "https://registry.npmjs.org/@workbuddy/cli/-/cli-1.0.3.tgz"
  version "1.0.3"
  sha256 :no_check

  license "MIT"

  livecheck do
    url "https://registry.npmjs.org/@workbuddy/cli/latest"
    strategy :json do |json|
      json["version"]
    end
  end

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  def caveats
    <<~EOS
      可用命令：workbuddy / wb。

      注意：本包是 npm 上的 @workbuddy/cli，与本仓 workbuddy（腾讯 WorkBuddy
      桌面端）同名不同物，不要混用；装卸升级请用全名
      `lz-lunzi/buket/workbuddy-cli`。
    EOS
  end

  test do
    assert_path_exists bin/"workbuddy"
    assert_path_exists bin/"wb"
    assert_predicate bin/"workbuddy", :executable?
  end
end
