# Omnigent Docker Compose 部署

基于 https://github.com/omnigent-ai/omnigent 项目的 Docker Compose 配置。

## 快速启动

```bash
docker compose up -d
docker compose logs omnigent  # 查看初始管理员密码
open http://localhost:8000
```

首次启动会自动创建管理员账户，密码打印在日志中并保存到 `/data/admin-credentials`。

## 默认配置

- 数据库密码：`[REDACTED — 见 gitignored 凭证层]`
- 服务端口：`8000`
- 认证模式：内置账户认证（accounts）

## OIDC 认证配置

需要使用 GitHub/Google 等 OAuth 认证时，编辑 `docker-compose.yml` 取消注释并配置：

```yaml
OMNIGENT_OIDC_ISSUER: https://github.com
OMNIGENT_OIDC_CLIENT_ID: Iv1.xxx
OMNIGENT_OIDC_CLIENT_SECRET: xxx
OMNIGENT_OIDC_COOKIE_SECRET: openssl rand -hex 32 生成
OMNIGENT_DOMAIN: omnigent.example.com
```

## 项目介绍

Omnigent 是开源 AI Agent 框架和元控制器，提供：
- 多 Agent 编排（Claude Code、Codex、Cursor、Pi）
- 跨设备协作
- 云端沙箱支持（Modal、Daytona）
- 策略治理