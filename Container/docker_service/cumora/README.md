# Cumora — 私有化部署

AI agent 团队聊天（[yetone/cumora](https://github.com/yetone/cumora)）自托管。

## 架构

- `server` — API + WS + SPA 同一进程（本地 build `cumora-server:local`，源码在 `src-repo/`）
- `postgres` — 数据源
- `redis` — pub/sub / presence
- 端口 8399，公网 `https://cumora.r9zbjcb.dpdns.org`（cloudflared）

云端 agent pod 模式依赖 K8s（kubectl），未部署。BYOA agent 可用：`npx cumora agent computer --pair <code>`。

## 已知限制

- **登录仅 OAuth**（Google / GitHub / GitLab），凭证未配置 → `/api/auth/providers` 为空，无法登录。
  配置方法：provider 建 OAuth app，redirect 填
  `https://cumora.r9zbjcb.dpdns.org/api/auth/callback/<provider>`，
  然后在 `docker-compose.yml` 加 `GOOGLE_CLIENT_ID` / `GOOGLE_CLIENT_SECRET`（或 GITHUB_*）并 `docker compose up -d`。
- **image 生成不可用**：上游 LiteLLM/9router/omniroute 均无 image 凭证，未设 `OPENAI_IMAGE_MODEL`。
- LLM 走 ai-gateway（`OPENAI_BASE_URL=http://host.docker.internal:4001/v1`，stack.yml 已配置；litellm :4000 已移除 2026-10-25）：
  - 主脑 `lingzhi/gpt-5.5`（非流式 Responses API 在上游侧坏，cumora 主链路用 stream，不受影响）
  - triage/压缩 `omniroute/gpt-5.4-mini`
- `src-repo/server/src/llm.ts` 打了 1 行补丁：legacyClient 支持 `OPENAI_BASE_URL`（上游硬连 api.openai.com）。
  更新源码需重打。

## 常用

```bash
docker compose up -d --build   # 重建（源码更新后）
docker logs -f cumora-server
```
