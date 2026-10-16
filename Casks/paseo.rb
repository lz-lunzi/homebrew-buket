cask "paseo" do
  version "0.11.4"

  on_macos do
    on_arm do
      sha256 "4ced2ca07d131d9c434b1dc3d8fe862c241c1dda746f22398dc18505e4b3fc8b"

      url "https://github.com/getpaseo/paseo/releases/download/v#{version}/Paseo-#{version}-arm64.dmg"
    end
    on_intel do
      sha256 "79bd318ae1a207f4be3748d9ee00fd56ee7c18b53363ee5122dc5298e8cba6e8"

      url "https://github.com/getpaseo/paseo/releases/download/v#{version}/Paseo-#{version}-x64.dmg"
    end
  end
  on_macos do
    depends_on macos: :big_sur

    app "Paseo.app"
  end
  on_linux do
    sha256 "0af093805537d411e54fee8c39fae40aaeca3158c35c0df7280ae71425128871"

    url "https://github.com/getpaseo/paseo/releases/download/v#{version}/Paseo-x86_64.AppImage"
  end
  on_linux do
    app_image "Paseo-x86_64.AppImage"
  end

  name "Paseo"
  desc "Orchestrate multiple coding agents from desktop and mobile"
  homepage "https://paseo.sh/"

  livecheck do
    url :url
    strategy :github_latest
  end
end
