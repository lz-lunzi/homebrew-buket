class VibeKanban < Formula
  desc "无冲突地并行编排 AI 编程智能体，并通过 diff 工具进行代码审查"
  homepage "https://www.vibekanban.com/"
  url "https://registry.npmjs.org/vibe-kanban/-/vibe-kanban-0.1.48.tgz"
  sha256 "1792d38d0054ff431a37becdad846f728546b046700e7581e7d0204bc001b142"
  license "MIT"

  depends_on "node"

  def install
    system "npm", "install", *std_npm_args
    bin.install_symlink libexec.glob("bin/*")
  end

  test do
    system bin/"vibe-kanban", "--version"
  end
end
