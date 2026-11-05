---
name: no-env-var-compose
version: 1.0.0
description: Docker Compose 配置禁止使用环境变量插值和 .env 文件，所有值硬编码以确保迁移部署即可用
keywords: ["docker-compose", "env-file", "migration", "deployment", "hardcode"]
trigger_words: ["环境变量", "迁移部署", "env_file", "compose 插值", "硬编码配置"]
tags: ["docker", "configuration", "deployment"]
---

# Compose 禁止环境变量规范

Docker Compose 文件禁止任何形式宿主机环境变量插值或 `.env` 文件依赖，确保服务目录复制后可直接 `docker compose up -d`。

> **2026-10-08 修订（git 强化脱敏）**：仓库已公开，真实凭证一律不入库。非敏感配置照旧硬编码主 compose；含真实密钥的 `environment` 行放各服务 `docker-compose.override.yml`（gitignored，compose 自动合并）。迁移部署时需另拷贝 override 文件。

## 禁止项

| 禁止 | 原因 |
|------|------|
| `${VAR}` / `${VAR:-default}` | 迁移目标机器无 .env，插值无效 |
| `env_file` 指令 | 部署不提供 .env，加载失败 |
| 脚本内 `$${VAR}` 作凭证 | 容器运行时无此环境变量 |
| 未声明 `.env` 依赖 | 部署不透明，迁移失败 |

## 正确做法

所有值直接写入 Compose 文件：

```yaml
# 正确：硬编码
environment:
  - DATABASE_URL=postgresql://<user>:<REDACTED>@<db-host>:5432/<db>
  - API_KEY=sk-xxxxx
  - PORT=8088
ports:
  - "8088:8088"
volumes:
  - ./data:/app/data

# 错误：禁止
environment:
  - DATABASE_URL=${DATABASE_URL}      # ← 迁移后无效
  - PORT=${PORT:-8088}                 # ← 迁移后无效
env_file: .env                         # ← 迁移后不存在
```

## 审计命令

```bash
# 1. 扫描所有 compose 文件中的 ${} 插值和 env_file
grep -rn '\${' --include='docker-compose*.yml' .
grep -rn 'env_file' --include='docker-compose*.yml' .
grep -rn '\.env' --include='docker-compose*.yml' .

# 2. 验证所有 compose 文件可解析
for f in $(find . -name 'docker-compose*.yml'); do
  docker compose -f "$f" config -q && echo "OK: $f" || echo "FAIL: $f"
done
```

预期：全部 `OK`，零 `${}` / `env_file` 匹配。

## 修复模式

### 1. `${VAR:-default}` → 直接写默认值

```yaml
# 前
- PORT=${PORT:-8088}

# 后
- PORT=8088
```

### 2. `env_file: .env` → 内联到 environment

```yaml
# 前
env_file: .env
environment:
  - DATABASE_URL=postgresql://...

# 后（将 .env 内容合并到 environment）
environment:
  - DATABASE_URL=postgresql://...
  - API_KEY=sk-xxxxx          # 从 .env 内联
```

### 3. 外部 .env 文件引用 → 合并到同一 environment 块

```yaml
# 前
env_file:
  - ./config/adapter.env
environment:
  - MAIN_VAR=value

# 后
environment:
  - MAIN_VAR=value
  - ADAPTER_VAR=value          # 从 adapter.env 内联
```

### 4. 脚本内 `$${VAR}` → 直接写硬值

```yaml
# 前
entrypoint: >
  /bin/sh -euc '
    mc alias set local http://minio:9000 "$${ACCESS_KEY}" "$${SECRET_KEY}"
  '
environment:
  - ACCESS_KEY=xxxxx           # 依赖运行时环境变量

# 后
entrypoint: >
  /bin/sh -euc '
    mc alias set local http://minio:9000 "xxxxx" "yyyyy"
  '
# environment 中可保留 ACCESS_KEY（供应用读取）或删除（若仅脚本用）
```

## 凭证分层（2026-10-08 起）

主 `docker-compose.yml`（入库）：结构与非敏感配置。

`docker-compose.override.yml`（gitignored）：真实密钥/密码/token，同样硬编码、无插值，不违反本规范：

```yaml
# docker-compose.override.yml —— 凭证层
services:
  service-name:
    environment:
      - API_KEY=sk-xxxxx
```

compose 按变量名合并，override 值覆盖主文件同 KEY。脚本类凭证用 `**/.secrets.env`（gitignored）+ `. "$(dirname "$0")/.secrets.env"` 引入。

## 相关文档

- `AGENTS.md` - docker 配置规范
- `.rules/rules.md` - Compose 配置规则、端口分配
- `skill://service-routing-tracker` - 服务路由追踪

---

**最后更新**: 2026-10-08
**维护**: Docker Service Workspace
