class Serena < Formula
  include Language::Python::Virtualenv

  desc "Coding agent toolkit providing semantic code retrieval and editing"
  homepage "https://oraios.github.io/serena"
  url "https://files.pythonhosted.org/packages/6f/95/0905a379bcde1d307b05627a2ff4ccabf18b98af3ed25da4a800c01fbd52/serena_agent-2.1.0-py3-none-any.whl"
  sha256 "cc6ae542c39b4de5d98cdf35a4ceb0b551f316c5f22e9d0f0b0c5f35d6b95d87"
  license "MIT"

  # 指向 PyPI JSON：默认策略把 GitHub 仓库的日期发布当版本号，结果是错的
  livecheck do
    url "https://pypi.org/pypi/serena-agent/json"
    strategy :json do |json|
      json.dig("info", "version")
    end
  end

  depends_on "python@3.12"

  def install
    virtualenv_install_with_resources
  end

  test do
    system python3, "-c", "import serena"
  end
end
