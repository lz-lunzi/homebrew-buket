class GithubStore < Formula
  desc "Free, open-source app store for GitHub releases with one-click installation"
  homepage "https://github.com/komi-store/komi-store"
  url "https://github.com/komi-store/komi-store/releases/download/v1.9.4/Komi-Store-x86_64.AppImage"
  version "1.9.4"
  sha256 "0244dcc248119a314d9a081ec6fcd806b6bdb4362c569c83e4aac0d77a33846b"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on arch: :x86_64
  depends_on :linux

  def install
    # AppImages need FUSE at runtime; extract-and-run works everywhere
    # (containers, systems without libfuse) at a small startup cost.
    libexec.install "Komi-Store-x86_64.AppImage" => "komi-store.AppImage"
    (bin/"komi-store").write_env_script libexec/"komi-store.AppImage", APPIMAGE_EXTRACT_AND_RUN: "1"
  end

  def caveats
    <<~EOS
      Komi Store — GitHub Releases app store (formerly "GitHub Store").

      Start the app:
        komi-store
    EOS
  end

  test do
    assert_path_exists libexec/"komi-store.AppImage"
  end
end
