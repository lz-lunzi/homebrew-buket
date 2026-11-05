# vicoa/ — Vicoa AI 编排器自托管（vicoa-ai/vicoa）

多机 coding agent 编排（Claude Code/Codex/OpenCode 等 40+），桌面+手机指挥。swarm 栈钉 ubuntu，P3。

- 上游：https://github.com/vicoa-ai/vicoa（SELF_HOSTING.md 为部署真经）
- 源码：ubuntu `/docker-data/build/vicoa-src`（vendor clone，含 submodule codex，禁止用于部署以外用途）
- 部署：`nodes/stack.sh vicoa deploy ubuntu`
- 端口：8319 web 面板 / 8320 backend REST / 8321 server（agent WS+MCP）
- 数据：postgres → jfs-ol `/docker-data/jfs-ol/vicoa/postgres`；JWT RS256 密钥 → 本地盘 `/docker-data/vicoa/keys`（凭证例外，轮换即全体 API key 失效）
- 凭证：`stack.override.yml`（POSTGRES_PASSWORD / INTERNAL_BROADCAST_TOKEN）
- 公网：`vicoa.r9zbjcb.dpdns.org`→web、`vicoa-api.r9zbjcb.dpdns.org`→backend、`vicoa-agent.r9zbjcb.dpdns.org`→server（`/ws` WebSocket 须过 Upgrade 头，edge tunnel 自动支持）

## 首次启用

1. `nodes/stack.sh vicoa deploy ubuntu`（migrate 跑完 4 服务起来）
2. 开 `https://vicoa.r9zbjcb.dpdns.org` 注册首个账号
3. **关门**：override 加 `BUILTIN_ALLOW_SIGNUP=false` 再 deploy 一次
4. 机器接入：CLI `pip install vicoa`，`VICOA_API_URL=https://vicoa-agent.r9zbjcb.dpdns.org` + `VICOA_AUTH_URL=https://vicoa.r9zbjcb.dpdns.org`，`vicoa --auth` 后 `vicoa daemon`

## 构建（镜像不发布，需在 ubuntu 本地构建）

```bash
# ssh ubuntu-1 后：
cd /docker-data/build/vicoa-src/backend && docker build -t vicoa-backend:local .
cd ../apps/web && docker build \
  --build-arg NEXT_PUBLIC_BACKEND_API_URL=https://vicoa-api.r9zbjcb.dpdns.org \
  --build-arg NEXT_PUBLIC_VICOA_WS_URL=wss://vicoa-agent.r9zbjcb.dpdns.org/ws \
  --build-arg NEXT_PUBLIC_AUTH_PROVIDER=builtin \
  --build-arg BASE_URL=https://vicoa.r9zbjcb.dpdns.org \
  -t vicoa-web:local .
```

`NEXT_PUBLIC_*` 烧进浏览器 bundle：改域名/鉴权方式必须重建 web 镜像。

## 已知坑

- `server` 必须单副本（WS ConnectionManager 进程内存态）
- `backend`↔`server` 靠 INTERNAL_BROADCAST_TOKEN 桥接，token 不一致 = 面板能开但实时不刷新
- 手机 App（商店版）连不上自托管（认证绑 Supabase），用手机浏览器开 web 面板
- 源码更新：`cd /docker-data/build/vicoa-src && git pull && git submodule update --init`，重建两镜像再 deploy
