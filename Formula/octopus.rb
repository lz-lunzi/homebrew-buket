class Octopus < Formula
  desc "LLM API aggregation & load balancing service for individuals"
  homepage "https://github.com/bestruirui/octopus"
  version "0.13.13"
  license "AGPL-3.0-or-later"
  head "https://github.com/bestruirui/octopus.git", branch: "dev"

  livecheck do
    url :stable
    strategy :github_latest
  end

  on_macos do
    on_arm do
      url "https://github.com/bestruirui/octopus/releases/download/v0.13.13/octopus-darwin-arm64.zip"
      sha256 "56217f15e7ef071ef53cb28c7cf52c05a3d4f918811116f758d90bffe95a5090"
    end
    on_intel do
      url "https://github.com/bestruirui/octopus/releases/download/v0.13.13/octopus-darwin-amd64.zip"
      sha256 "6ae44624f7f016946521d27751c2bbae34c466e33351e7b7cb7933fc48f3d8fb"
    end
  end

  on_linux do
    on_arm do
      url "https://github.com/bestruirui/octopus/releases/download/v0.13.13/octopus-linux-arm64.zip"
      sha256 "59b3c64a48efe725a3db2cc7ce25a5194297afa8a5311bb9e7efd5fdd763d5c7"
    end
    on_intel do
      url "https://github.com/bestruirui/octopus/releases/download/v0.13.13/octopus-linux-amd64.zip"
      sha256 "24ccfddfbe7710e8e045d57042d3d3f76a83a313a4c4cb3964fa72786766607f"
    end
  end

  def install
    bin.install "octopus"
  end

  service do
    run [opt_bin/"octopus", "start"]
    keep_alive true
    working_dir var
    log_path var/"log/octopus.log"
    error_log_path var/"log/octopus.log"
  end

  def caveats
    <<~EOS
      Octopus is an LLM API aggregation and load balancing service.

      Default credentials (please change after first login):
        Username: admin
        Password: admin

      To start the service:
        octopus start

      Or use Homebrew services:
        brew services start octopus

      Access the web UI at: http://localhost:8080

      For more information, visit: https://github.com/bestruirui/octopus
    EOS
  end

  test do
    assert_match "octopus version #{version}", shell_output("#{bin}/octopus version", 1)
  end
end
