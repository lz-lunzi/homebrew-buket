class SolPi < Formula
  desc "Token-efficiency extension for the Pi coding agent (SoL-Pi)"
  homepage "https://github.com/NVlabs/SoL-Pi"
  url "https://github.com/NVlabs/SoL-Pi/archive/41fa7e0e230bedc5e639aed2e7b9cc5698726db1.tar.gz"
  version "0.1.0-41fa7e0"
  sha256 "49f7e5323eeaa866dbe3f8285f5de05b2bf2fb93f03a5c3765f27b11b39e5d15"
  license "MIT"

  livecheck do
    skip "No upstream releases or tags"
  end

  depends_on "pi-coding-agent"

  # SoL-Pi has no upstream tags/releases; bump commit + sha256 manually.

  def install
    prefix.install Dir["*"]
  end

  def caveats
    <<~EOS
      SoL-Pi 源码已安装到：
        #{opt_prefix}

      注册到 Pi（用户级，写入 ~/.pi/agent/）：
        pi install #{opt_prefix} --approve

      仅当前项目启用（写入 <project>/.pi/）：
        pi install #{opt_prefix} --local --approve

      配置模板：
        cp #{opt_prefix}/sol-pi.example.json ~/.pi/agent/sol-pi.json

      注意：SoL-Pi 上游 README 针对 pi 0.85.1 测试，homebrew/core 的
      pi-coding-agent 版本可能更新；若加载失败请等上游适配或降级 pi。
    EOS
  end

  test do
    assert_path_exists prefix/"src/sol-pi/index.ts"
    assert_path_exists prefix/"sol-pi.example.json"
  end
end
