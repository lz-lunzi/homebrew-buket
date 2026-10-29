class Crush < Formula
  desc "Glamourous config manager for your app"
  homepage "https://github.com/charmbracelet/crush"
  url "https://github.com/charmbracelet/crush/archive/refs/tags/v0.98.2.tar.gz"
  sha256 "bb6868fa9597c75eb6025d1629b81f803ec0868ab621fbb057a9dada4dae37b3"
  license "MIT"
  head "https://github.com/charmbracelet/crush.git", branch: "main"

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w")
  end

  test do
    system bin/"crush", "--version"
  end
end
