# Paperclip Docker Service Management

## Overview

Paperclip 是一个 AI Agent 管理平台，支持多种 AI Agent 运行时。本文档记录了在 Docker 环境中的配置和管理方法。

## Service Information

| 项目 | 值 |
|-----|-----|
| **服务地址** | https://paperclip.r9zbjcb.dpdns.org/ |
| **本地端口** | 30002 (映射到容器 3000) |
| **数据库端口** | 5433 (PostgreSQL) |
| **配置目录** | `/Users/liu/Code/docker-service/paperclip/` |

## Installed Agents

| Agent | 版本 | 状态 | 自定义 API 端点 |
|-------|------|------|----------------|
| Claude Code | 2.1.177 | ✅ 预装 | `ANTHROPIC_BASE_URL` |
| Codex | 0.139.0 | ✅ 预装 | `~/.codex/config.toml` |
| Gemini CLI | 0.46.0 | ✅ 预装 | 仅官方 API |
| OpenCode | 1.17.7 | ✅ 预装 | 需手动 login |
| Pi | 0.79.6 | ✅ 安装 | `~/.pi/agent/models.json` |

## Directory Structure

```
paperclip/
├── config/
│   ├── config.json          # Paperclip 主配置 (allowedHostnames)
│   ├── pi-adapter.env       # Pi adapter 环境变量
│   ├── pi-models.json       # Pi 自定义 provider 配置
│   └── codex-config.toml    # Codex 配置文件
├── scripts/
│   ├── init-entrypoint.sh   # 启动初始化脚本
│   └── update-pi-model.sh   # 更新 Pi 模型脚本
├── data/                    # 应用数据 (git ignored)
├── instance/                # 实例数据 (git ignored)
├── postgres-data/           # 数据库数据 (git ignored)
├── skill/
│   └── SKILL.md             # 本文档
├── docker-compose.yml
└── README.md
```

## Configuration Files

### Environment Variables (docker-compose.yml)

```yaml
environment:
  # OpenAI 兼容 API
  - OPENAI_API_KEY=sk-xxx
  - OPENAI_API_BASE=https://9router.r9zbjcb.dpdns.org/v1

  # Anthropic 兼容配置
  - ANTHROPIC_API_KEY=sk-xxx
  - ANTHROPIC_BASE_URL=https://9router.r9zbjcb.dpdns.org

  # Gemini 配置
  - GEMINI_API_KEY=xxx
  - GEMINI_SANDBOX=false
```

### Pi Configuration (config/pi-models.json)

配置自定义 API 端点：

```json
{
  "providers": {
    "openai": {
      "baseUrl": "https://9router.r9zbjcb.dpdns.org/v1",
      "models": [
        { "id": "auto", "name": "Auto (Free)", "context": 128000, "maxOutput": 8192 }
      ]
    },
    "anthropic": {
      "baseUrl": "https://9router.r9zbjcb.dpdns.org",
      "models": [
        { "id": "auto", "name": "Auto (Free)", "context": 128000, "maxOutput": 8192 }
      ]
    }
  }
}
```

### Codex Configuration (config/codex-config.toml)

```toml
[api]
base_url = "https://9router.r9zbjcb.dpdns.org/v1"

[model]
default = "auto"
```

### Paperclip Instance Config (config/config.json)

```json
{
  "allowedHostnames": [
    "paperclip.r9zbjcb.dpdns.org",
    "localhost"
  ]
}
```

## Common Commands

### Service Management

```bash
# 启动服务
cd /Users/liu/Code/docker-service/paperclip
docker compose up -d

# 停止服务
docker compose down

# 重启服务
docker compose restart

# 查看日志
docker logs paperclip-server -f

# 查看容器状态
docker compose ps
```

### Agent Configuration

```bash
# 更新 Pi 模型配置
./scripts/update-pi-model.sh openai/auto

# 进入容器
docker exec -it paperclip-server bash

# 测试 Claude CLI
docker exec paperclip-server claude -p "hello"

# 测试 Codex CLI
docker exec paperclip-server codex exec "hello"

# 测试 Pi CLI
docker exec paperclip-server pi -p "hello" --model openai/auto

# 查看 Pi 可用模型
docker exec paperclip-server pi --list-models
```

### Database Operations

```bash
# 连接数据库
docker exec -it paperclip-postgres psql -U paperclip -d paperclip

# 查看 agents 表
docker exec paperclip-postgres psql -U paperclip -d paperclip -c "SELECT name, adapter_type, status FROM agents;"

# 更新 agent 配置
docker exec paperclip-postgres psql -U paperclip -d paperclip -c "
UPDATE agents
SET adapter_config = jsonb_set(adapter_config, '{model}', '\"openai/auto\"')
WHERE adapter_type = 'pi_local';
"
```

### Plugin Management

```bash
# 编译插件（如果 dist 不存在）
docker exec paperclip-server sh -c 'cd /app/packages/plugins/plugin-llm-wiki && pnpm build'

# 查看插件目录
docker exec paperclip-server ls -la /app/packages/plugins/
```

## Troubleshooting

### Container Health Check

```bash
# 检查服务健康
curl -s https://paperclip.r9zbjcb.dpdns.org/api/health

# 检查容器内服务
docker exec paperclip-server wget -qO- http://localhost:3000/api/health
```

### Agent Not Found Error

如果遇到 "Command not found in PATH" 错误：

1. 检查 CLI 工具是否安装：
```bash
docker exec paperclip-server which claude codex gemini opencode pi
```

2. Pi 需要手动安装，已在 init 脚本中处理

### API Timeout/Error

1. 检查 API 端点配置：
```bash
docker exec paperclip-server env | grep -E "OPENAI|ANTHROPIC"
```

2. 检查自定义配置文件：
```bash
docker exec paperclip-server cat /paperclip/.pi/agent/models.json
docker exec paperclip-server cat /paperclip/.codex/config.toml
```

3. 测试 API 连通性：
```bash
curl -s "https://9router.r9zbjcb.dpdns.org/v1/models" \
  -H "Authorization: Bearer sk-xxx" | jq '.data[].id' | head -10
```

### Plugin Installation Failed

如果插件安装失败提示 "no manifest found"：

```bash
# 编译插件
docker exec paperclip-server sh -c 'cd /app/packages/plugins/plugin-llm-wiki && pnpm build'

# 验证 dist 目录
docker exec paperclip-server ls -la /app/packages/plugins/plugin-llm-wiki/dist/
```

## API Endpoints

| Endpoint | 说明 |
|----------|------|
| `/api/health` | 服务健康检查 |
| `/api/agents` | Agent 列表 |
| `/api/plugins/install` | 安装插件 |
| `/api/companies/{id}/agents` | 公司下的 Agent |

## Resources

- Paperclip GitHub: https://github.com/paperclipai/paperclip
- Paperclip Docs: https://paperclip.ai/docs
- Docker Image: `ghcr.io/paperclipai/paperclip:latest`
- Pi CLI: https://pi.dev/

## Change Log

- 2026-06-17: 初始配置，添加 Pi agent，配置自定义 API 端点
- 2026-06-17: 添加 Codex 配置，编译插件支持
