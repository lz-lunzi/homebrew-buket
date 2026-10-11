cask "removemacai" do
  version "1.1.0"
  sha256 "6119e9b5e6ec2517a30778e2cc34090e29ff872878d94ec53cd69485b9aab7e2"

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
