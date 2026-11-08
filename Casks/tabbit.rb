cask "tabbit" do
  version "1.0.32"

  # 官方（releases.tabbit.ai / go.tabbit.ai）不发布任何校验值：无 latest*.yml、
  # 无 SHASUMS、下载页与 CDN 均无哈希字段（已穷举）。按 AGENTS「校验值获取」
  # 规则使用 :no_check，不单独下载算哈希。
  sha256 :no_check

  url "https://releases.tabbit.ai/upgrade/mac/stable_arm_intl/Tabbit_stable_arm_intl_#{version}.dmg"
  name "Tabbit"
  desc "Meituan AI-native browser with built-in multi-model chat and agent mode"
  homepage "https://go.tabbit.ai/"

  livecheck do
    skip "No version API or updater feed; version discovered by HEAD-probing versioned release URLs"
  end

  depends_on macos: :monterey

  app "Tabbit.app"

  zap trash: [
    "~/Library/Application Support/Tabbit",
    "~/Library/Caches/Tabbit",
    "~/Library/Preferences/com.tabbit-ai.Tabbit.plist",
  ]
end
