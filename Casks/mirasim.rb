cask "mirasim" do
  version "0.0.846"
  # 官方下载页与 CDN 均不提供校验值（latest*.yml 403）；
  # 按 AGENTS「校验值获取（禁止下载算哈希）」不本地下载计算，用 :no_check。
  sha256 :no_check

  url "https://cdn-assets.mirasim.ai/mirasim/releases/v#{version}/Mirasim-#{version}-arm64.dmg"
  name "Mirasim"
  desc "Multiplayer AI agent workspace (AgentSpace) for team collaboration"
  homepage "https://mirasim.ai/"

  livecheck do
    url "https://mirasim.ai/download"
    regex(/Mirasim[._-]v?(\d+(?:\.\d+)+)[._-]arm64\.dmg/i)
  end

  depends_on :macos

  app "Mirasim.app"
end
