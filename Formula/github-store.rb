class GithubStore < Formula
  desc "Free, open-source app store for GitHub releases with one-click installation"
  homepage "https://github.com/komi-store/komi-store"
  version "1.9.2"
  license "Apache-2.0"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on :linux
  depends_on arch: :x86_64

  url "https://github.com/komi-store/komi-store/releases/download/v1.9.2/Komi-Store-x86_64.AppImage"
  sha256 "e3a883c0ad1dd54e110607a187ba52c1ba9aaa23982549204615d234414f0ae0"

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
