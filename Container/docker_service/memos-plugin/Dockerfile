FROM node:20-slim

WORKDIR /app

RUN sed -i 's|deb.debian.org|mirrors.ustc.edu.cn|g' /etc/apt/sources.list.d/debian.sources 2>/dev/null \
    && apt-get update && apt-get install -y --no-install-recommends \
    python3 make g++ ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && npm config set registry https://registry.npmmirror.com

# 依赖清单从宿主机带过来，容器内安装（native 模块按 linux 编译）
COPY package.json package-lock.json* ./
RUN npm ci --omit=dev --no-audit --no-fund --ignore-scripts 2>/dev/null || npm install --omit=dev --no-audit --no-fund --ignore-scripts
RUN npm rebuild better-sqlite3

COPY run.sh /app/run.sh
RUN chmod +x /app/run.sh

EXPOSE 18799
HEALTHCHECK --interval=30s --timeout=10s --retries=10 --start-period=90s \
  CMD curl -sf http://127.0.0.1:18799/api/v1/health || exit 1

CMD ["/app/run.sh"]
