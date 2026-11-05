# octop:chromium —— 官方镜像 + 内置 Playwright Chromium（2026-10-11）
#
# 背景：ubuntu 直连 cdn.playwright.dev 下载 0B/s，UI 自动安装必失败；
#       npmmirror 镜像实测 ~3MB/s。将 Chromium bake 进镜像，容器自带、
#       recreate 不丢、需要浏览器时直接启用（octop 检测到已装即跳过下载）。
#
# 构建（ubuntu-1，基础镜像 ghcr.nju.edu.cn 已在本地）：
#   docker build -t octop:chromium /docker-data/octop/
# 升级官方版本时改 FROM tag 重跑，stack.yml image 用 octop:chromium。
FROM ghcr.nju.edu.cn/tencentcloud/octop:1.0.1

ENV PLAYWRIGHT_DOWNLOAD_HOST=https://cdn.npmmirror.com/binaries/playwright \
    PLAYWRIGHT_BROWSERS_PATH=/root/.cache/ms-playwright

# --with-deps 同时装入 Chromium 运行库与字体（build 单进程无 apt 锁冲突）
RUN /app/.venv/bin/python -m playwright install --with-deps chromium \
    && rm -rf /var/lib/apt/lists/*
