# laya-server

LAYA 结构化决策模型（System One 推理）自托管 API + Web UI，1Panel-dev 出品，兼容 TypeSafe Jev API 格式。上游：<https://github.com/1Panel-dev/laya-server>

## 部署

- swarm 栈钉 ubuntu（primary），`nodes/stack.sh laya-server deploy ubuntu`
- 镜像 `1panel/laya-server:latest` 内置 multilingual 模型（HF_HUB_OFFLINE=1，无外网下载）
- 数据 `/data`（sqlite + hf-cache）→ 节点本地盘 `/docker-data/laya-server`（SQLite 单文件数据库例外，不上 jfs-ol）
- 端口 8308（上游 8080）；仅 Tailscale 内网，未上公网（无 cloudflared ingress）

## 凭证

- 用户名 `admin`；密码经 gitignored `stack.override.yml` 注入 `LAYA_ADMIN_PASSWORD`，见 `.codem/memory/local.md`
- 登录后 **API Keys** 页面创建 API key（只显示一次）；API 调用 `POST /v1/systemone`，Bearer 鉴权

## 健康检查

- `/health/live`：存活（swarm healthcheck 用）
- `/health/ready`：模型文件就绪检查
