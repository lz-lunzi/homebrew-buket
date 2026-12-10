class QodercliCn < Formula
  desc "Qoder AI CLI CN - Terminal-based AI coding assistant (China edition)"
  homepage "https://qoder.cn"
  version "1.1.109"
  license "MIT"

  # CN 版独立产品线：分发域名 static.qoder.com.cn，二进制名 qoderclicn，版本节奏与国际版 qodercli 不同步。
  # 顶层 url/sha256 为占位（tap 解析/readall 用），实际下载由下方平台块覆盖。值取自官方 linux-x64。
  url "https://static.qoder.com.cn/qoder-cli-cn/releases/1.1.109/qoderclicn-linux-x64.tar.gz"
  sha256 "95ccbc0268d54307cd4c1c5f2ab67da8f8819d61010a87814c814d69079e56cc"

  livecheck do
    url "https://static.qoder.com.cn/qoder-cli-cn/channels/manifest.json"
    regex(/"latest"\s*:\s*"(\d+(?:\.\d+)+)"/i)
    strategy :json do |json, regex|
      json["latest"]&.scan(regex)&.map { |match| match[0] }
    end
  end

  on_macos do
    on_arm do
      url "https://static.qoder.com.cn/qoder-cli-cn/releases/1.1.109/qoderclicn-darwin-arm64.tar.gz"
      sha256 "fef9101cd4db9eb48ed6b42ecbf652197b78d06e025084973f9e9cb835b7cb77"
    end
    on_intel do
      url "https://static.qoder.com.cn/qoder-cli-cn/releases/1.1.109/qoderclicn-darwin-x64.tar.gz"
      sha256 "5b86d88c711348a9566903f8009a4471ff2ccf846c5ae70bfc75fe9b331149b9"
    end
  end

  on_linux do
    on_arm do
      url "https://static.qoder.com.cn/qoder-cli-cn/releases/1.1.109/qoderclicn-linux-arm64.tar.gz"
      sha256 "e0065f0454c4fe3745970b4389068413a1a0497b28da902b78a8f1624305a981"
    end
    on_intel do
      url "https://static.qoder.com.cn/qoder-cli-cn/releases/1.1.109/qoderclicn-linux-x64.tar.gz"
      sha256 "95ccbc0268d54307cd4c1c5f2ab67da8f8819d61010a87814c814d69079e56cc"
    end
  end

  def install
    bin.install "qoderclicn"
  end

  def caveats
    <<~EOS
      Qoder CLI CN (中国版) - AI-powered coding assistant for terminal.

      与国际版 (qodercli) 账号体系独立，二进制名不同 (qoderclicn)，可并存安装。

      Get started:
        qoderclicn --help

      Visit https://qoder.cn for more information.
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/qoderclicn --version")
  end
end
