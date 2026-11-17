cask "removemacai" do
  version "1.2.1"
  sha256 "f1d17285be5d955141f7692939c07994351ebd3f41afc5ae7ff5d1f3253011f5"

  url "https://github.com/omlahore/RemoveMacAI/releases/download/v#{version}/RemoveMacAI.zip"
  name "RemoveMacAI"
  desc "Turn off Apple Intelligence, analytics, ads and pop-ups"
  homepage "https://github.com/omlahore/RemoveMacAI"

  livecheck do
    url "https://github.com/omlahore/RemoveMacAI/releases"
    strategy :github_latest
  end

  depends_on arch: :arm64
  depends_on macos: :golden_gate

  app "RemoveMacAI.app"
end
