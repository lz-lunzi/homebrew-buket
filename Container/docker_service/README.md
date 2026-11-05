# Docker Service 部署配置

本目录包含多个项目的 Docker Compose 部署配置。

## 目录结构

├── omnigent/          # Omnigent AI Agent 框架部署配置
├── openclaw/          # OpenClaw Agent 部署配置
├── omniroute/         # OmniRoute AI 模型路由服务
├── paperclip/         # Paperclip AI 编码代理
├── cloudflared/       # Cloudflare Tunnel 内网穿透
├── marzban/           # Marzban X-ray 代理管理
├── hiddify/           # Hiddify Manager 代理管理
├── 3x-ui/             # 3X-UI Xray 管理面板
├── headroom/          # Headroom 代理工具
├── mihomo/            # Mihomo 代理核心
└── README.md          # 本文件
```

## Omnigent

AI Agent 框架和元控制器，提供统一的编排层来管理多个 AI Agent 运行时。

快速启动：
```bash
cd omnigent
./bootstrap.sh
docker compose up -d
```

详细说明请查看 `omnigent/README.md`。

## 镜像加速

`ghcr.io` 镜像可用 `ghcr.milu.moe` 加速拉取。

示例：
```bash
# 原始地址
docker pull ghcr.io/chopratejas/headroom:latest

# 加速地址
docker pull ghcr.milu.moe/chopratejas/headroom:latest

# 如需兼容原 compose/镜像名，可重新打标签
docker tag ghcr.milu.moe/chopratejas/headroom:latest ghcr.io/chopratejas/headroom:latest
```

适用于本仓库里所有 `ghcr.io/*` 镜像。test
