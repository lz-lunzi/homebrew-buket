class AntigravityCli < Formula
  desc "Terminal-first surface to interact with Google Antigravity agents"
  homepage "https://antigravity.google/product/antigravity-cli"
  version "1.4.3"
  license :cannot_represent

  # 官方不分发版本归档页；唯一的版本来源是安装脚本查询的
  # release-manifest 服务（version/url/sha512 三元组）。URL 里的
  # build id（-4577820882632704）只随 manifest 公布，升级时以
  # linux_amd64.json 为准同步三平台版本目录与哈希。
  # 用常量引用避免 livecheck url 与 on_* 块内 url 被误判为同一地址。
  MANIFEST_URL = "https://antigravity-cli-auto-updater-974169037036.us-central1.run.app/manifests/linux_amd64.json".freeze

  livecheck do
    url MANIFEST_URL
    strategy :json do |json|
      json["version"]
    end
  end

  # 官方仅分发预编译单文件二进制（tarball 内为 `antigravity`，
  # 官方安装脚本落盘为 `agy`）。Mac 只列 arm64（本仓库用户均为
  # M 系列芯片）；Linux 只考虑 x86_64。
  on_macos do
    on_arm do
      url "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.4.3-4577820882632704/darwin-arm/cli_mac_arm64.tar.gz"
      sha256 "be7a40acd87ff43e453ae216e57843919c77dc7c0278ba2d97e21591fc3b27cb"
    end
  end

  on_linux do
    on_intel do
      url "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.4.3-4577820882632704/linux-x64/cli_linux_x64.tar.gz"
      sha256 "319b2cb3240d244930bd077033b466941fd7ba6f0881d783eee801dbd2fb9371"
    end
  end

  def install
    bin.install "antigravity" => "agy"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/agy --version")
  end
end
