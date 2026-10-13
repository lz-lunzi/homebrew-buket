class Freebuff < Formula
  desc "The world's strongest free coding agent"
  homepage "https://freebuff.com"

  url "https://registry.npmjs.org/freebuff/-/freebuff-0.2.27.tgz"
  sha256 "b48dfb41f1cc49ad9cfced97b30523e8b854cb79429c9da6bd969c68b1195b3d"
  license "MIT"

  depends_on "node"

  livecheck do
    url "https://registry.npmjs.org/freebuff/latest"
    regex(/"version":\s*"?(\d+(?:\.\d+)+)"?/i)
  end

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    # 首次运行需联网下载 ~50MB 平台二进制，CI 环境不保证可用，
    # 只验证安装产物完整。
    assert_predicate bin/"freebuff", :executable?
  end
end
