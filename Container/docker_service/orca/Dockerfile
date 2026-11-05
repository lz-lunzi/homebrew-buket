# COPY 本地 AppImage → extract → 运行。
# ponytail: 宿主机预下载 AppImage 放同目录，避免容器内网络问题。
#           升级 = 替换 AppImage 文件 + 重建镜像（data 卷隔离，状态不丢）。
#           多架构：arm64 用 orca-linux-arm64.AppImage，amd64 用 orca-linux.AppImage。

FROM ubuntu:24.04 AS extract
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends zlib1g-dev ca-certificates \
    && rm -rf /var/lib/apt/lists/*
# 本地预下载的 AppImage（curl/wget 拉取 release asset）
COPY orca-linux-arm64.AppImage /tmp/orca.AppImage
RUN chmod +x /tmp/orca.AppImage && \
    cd /opt && /tmp/orca.AppImage --appimage-extract && \
    rm /tmp/orca.AppImage

# 运行时层：装 Electron 依赖 + Xvfb
FROM ubuntu:24.04
ARG LIBASOUND_PACKAGE=libasound2t64

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
      bash ca-certificates curl dbus-x11 jq \
      libatk-bridge2.0-0 libatspi2.0-0 \
      "${LIBASOUND_PACKAGE}" \
      libdrm2 libgbm1 libgtk-3-0 libnss3 \
      libxcomposite1 libxdamage1 libxfixes3 \
      libxkbcommon0 libxrandr2 libxss1 \
      procps util-linux xauth xvfb zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

RUN useradd --create-home --shell /bin/bash orca

COPY --from=extract /opt/squashfs-root /opt/orca/squashfs-root
RUN chown -R root:root /opt/orca && chmod -R 755 /opt/orca

USER orca
ENV HOME=/home/orca
ENV XDG_CONFIG_HOME=/home/orca/.config
ENV XDG_CACHE_HOME=/home/orca/.cache
ENV LIBGL_ALWAYS_SOFTWARE=1
ENV DISPLAY=:99

EXPOSE 6768

# Xvfb 自启 + serve。--no-sandbox 因容器内无 Chromium setuid 沙箱（官方文档同款）。
# --pairing-address 由 compose command 传入（迁移时改地址）。
ENTRYPOINT ["/bin/bash", "-c", "Xvfb :99 -screen 0 1280x1024x24 -nolisten tcp & sleep 1 && exec /opt/orca/squashfs-root/AppRun --no-sandbox serve --port 6768 --json \"$@\"", "--"]
