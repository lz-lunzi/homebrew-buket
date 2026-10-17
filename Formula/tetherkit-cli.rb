# 命令行工具（macOS 专属）。源码构建：feth(if_fake) + Darwin BPF 无内核扩展实现
# RNDIS，把 USB 网络共享设备暴露成一个 macOS 网卡。图形界面另有 formula。
class TetherkitCli < Formula
  desc "Userspace RNDIS driver that exposes USB tethering devices as a macOS NIC"
  homepage "https://github.com/XiaoMiku01/TetherKit"
  url "https://github.com/XiaoMiku01/TetherKit/archive/refs/tags/v0.1.5.tar.gz"
  sha256 "a99d5c8497fa9dc145ebbaf307350a7c9a8b5ae0be638a000f88cb627234690e"
  license "MIT"
  head "https://github.com/XiaoMiku01/TetherKit.git", branch: "main"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "cmake" => :build
  depends_on "libusb"
  # feth(if_fake) + Darwin BPF：macOS 专属。实际下限 13.3（libc++ std::to_chars），
  # Homebrew 粒度只到大版本，13.0–13.2 会在 configure 阶段明确报错。
  depends_on macos: :ventura

  def install
    system "cmake", "-S", ".", "-B", "build",
           "-DTETHERKIT_BUILD_TESTS=OFF",
           "-DTETHERKIT_BUILD_BENCHMARKS=OFF",
           *std_cmake_args
    system "cmake", "--build", "build"
    system "cmake", "--install", "build"
  end

  def caveats
    <<~EOS
      创建 feth 网卡与打开 /dev/bpf* 需要 root：
        sudo tetherkit-cli

      列出设备不需要 root：
        tetherkit-cli --list
    EOS
  end

  test do
    # 不与 Homebrew 的 version 比较：--HEAD 安装时它是 "HEAD-<sha>"，
    # 而二进制打印的是 CMake 里的 PROJECT_VERSION。
    assert_match(/^TetherKit \d+\.\d+\.\d+ /, shell_output("#{bin}/tetherkit-cli --version"))
    # 未插设备也应正常退出（RNDIS 设备不是测试前提）。
    system bin/"tetherkit-cli", "--list"
  end
end
