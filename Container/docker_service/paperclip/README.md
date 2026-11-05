# Paperclip Agent Configuration

## 已安装的 Agent

| Agent | 版本 | 自定义 API 端点支持 | 配置方式 |
|-------|------|-------------------|----------|
| **Claude Code** | 2.1.177 | ✅ | 环境变量 `ANTHROPIC_BASE_URL` |
| **Codex** | 0.139.0 | ✅ | `~/.codex/config.toml` |
| **Gemini CLI** | 0.46.0 | ❌ | 仅支持官方 Google API |
| **OpenCode** | 1.17.7 | ⚠️ | 需要手动 `opencode providers login` |
| **Pi** | 0.79.6 | ✅ | `~/.pi/agent/models.json` |

## 配置文件

```
config/
├── config.json          # Paperclip 主配置
├── pi-adapter.env       # Pi adapter 环境变量
├── pi-models.json       # Pi 自定义 provider 配置
└── codex-config.toml    # Codex 配置文件
```

### 环境变量 (docker-compose.yml)

```yaml
environment:
  # OpenAI 兼容 API
  - OPENAI_API_KEY=sk-xxx
  - OPENAI_API_BASE=https://9router.example.com/v1

  # Anthropic 兼容配置
  - ANTHROPIC_API_KEY=sk-xxx
  - ANTHROPIC_BASE_URL=https://9router.example.com

  # Gemini 配置
  - GEMINI_API_KEY=xxx
```

### Pi 配置 (config/pi-models.json)

```json
{
  "providers": {
    "openai": {
      "baseUrl": "https://9router.example.com/v1"
    },
    "anthropic": {
      "baseUrl": "https://9router.example.com"
    }
  }
}
```

### Codex 配置 (config/codex-config.toml)

```toml
[api]
base_url = "https://9router.example.com/v1"

[model]
default = "auto"
```

## 自定义 API 端点支持详情

### ✅ Claude Code
- 自动读取 `ANTHROPIC_BASE_URL` 环境变量
- 无需额外配置文件

### ✅ Codex
- 通过 `~/.codex/config.toml` 配置 `base_url`
- 启动时自动从 `/codex-config.toml` 复制

### ✅ Pi
- 通过 `~/.pi/agent/models.json` 配置 `baseUrl`
- 启动时自动从 `/pi-models.json` 复制

### ⚠️ OpenCode
- 需要交互式登录: `opencode providers login`
- 或手动配置 `~/.local/share/opencode/auth.json`

### ❌ Gemini CLI
- 仅支持官方 Google API
- 不支持自定义端点

## 快速命令

### 更新 Pi 模型
```bash
./scripts/update-pi-model.sh openai/auto
```

### 重启服务
```bash
docker compose down && docker compose up -d
```

### 查看日志
```bash
docker logs paperclip-server -f
```

### 测试 Agent
```bash
# 测试 Claude
docker exec paperclip-server claude -p "hello"

# 测试 Codex
docker exec paperclip-server codex exec "hello"

# 测试 Pi
docker exec paperclip-server pi -p "hello" --model openai/auto
```
