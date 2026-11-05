# Omniroute - AI 模型路由服务

Omniroute 是一个免费的 AI 模型路由服务，提供 OpenAI 兼容的 API，聚合多个免费的 AI 模型提供商。

## 服务信息

- **外网地址**: http://omniroute.r9zbjcb.dpdns.org
- **本地地址**: http://localhost:20129
- **管理密码**: `[REDACTED — 见 gitignored 凭证层]`
- **API Key**: `<REDACTED>` (测试用)
- **可用模型**: 62+ 个免费模型

## 快速开始

### 启动服务

```bash
cd /Users/liu/Code/docker-service/omniroute
docker-compose up -d
```

### 测试 API

```bash
# 列出所有模型
curl http://localhost:20129/v1/models \
  -H "Authorization: Bearer <REDACTED>"

# 聊天请求
curl -X POST http://localhost:20129/v1/chat/completions \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer <REDACTED>" \
  -d '{
    "model": "oc/deepseek-v4-flash-free",
    "messages": [{"role": "user", "content": "Hello"}]
  }'
```

## 推荐模型

### 高性能模型

- `oc/deepseek-v4-flash-free` - DeepSeek V4 Flash (1M context, reasoning)
- `oc/minimax-m3-free` - MiniMax M3 (1M context, reasoning)
- `oc/[REDACTED]-free` - Qwen 3.6 Plus (200K context, vision support)

### 快速模型

- `ddgw/gpt-4o-mini` - GPT-4o Mini (128K context, vision support)
- `ddgw/claude-3-5-haiku-20241022` - Claude 3.5 Haiku (200K context, vision support)

### 特殊模型

- `tllm/GPT_5_4` - GPT-5.4 Free (400K context)
- `tllm/claude_opus_4` - Claude Opus 4 Free (200K context)
- `tllm/gemini_3_flash` - Gemini 3 Flash (1M context, vision support)

## 配置优化

### 当前配置特性

1. **API 认证**: 已启用 MASTER_KEY 认证
2. **资源限制**: CPU 2核，内存 1GB
3. **日志持久化**: 日志保存到 `./logs` 目录
4. **缓存**: 启用响应缓存，TTL 1小时
5. **并发控制**: 最大 100 并发请求

### 可选优化

#### 启用 Redis 限流

编辑 `docker-compose.yml`，取消 Redis 相关配置的注释：

```yaml
# 取消 REDIS_URL 注释
REDIS_URL: redis://redis:6379

# 取消 Redis 服务定义
redis:
  image: redis:7-alpine
  ...
```

然后重启服务：

```bash
docker-compose up -d
```

#### 添加自定义 Provider

Omniroute 支持添加自定义 AI 服务提供商。访问管理界面进行配置：

1. 访问 http://omniroute.r9zbjcb.dpdns.org/login
2. 使用密码 `[REDACTED — 见 gitignored 凭证层]` 登录
3. 在 Dashboard 中配置 Provider

## 监控与维护

### 查看日志

```bash
# 实时日志
docker logs -f omniroute

# 最近日志
docker logs --tail 100 omniroute
```

### 资源监控

```bash
docker stats omniroute --no-stream
```

### 健康检查

```bash
curl -f http://localhost:20129/v1/models
```

## 故障排查

### 容器无法启动

1. 检查端口占用：`lsof -i :20129`
2. 查看日志：`docker logs omniroute`
3. 检查资源限制：`docker stats omniroute`

### API 响应慢

1. 检查网络连接
2. 切换到更快的模型
3. 启用 Redis 缓存

### 认证失败

确保请求包含正确的 Authorization 头：

```bash
-H "Authorization: Bearer <REDACTED>"
```

## 集成示例

### Python (OpenAI SDK)

```python
from openai import OpenAI

client = OpenAI(
    api_key="<REDACTED>",
    base_url="http://omniroute.r9zbjcb.dpdns.org/v1"
)

response = client.chat.completions.create(
    model="oc/deepseek-v4-flash-free",
    messages=[{"role": "user", "content": "Hello"}]
)
print(response.choices[0].message.content)
```

### JavaScript/TypeScript

```javascript
const response = await fetch('http://omniroute.r9zbjcb.dpdns.org/v1/chat/completions', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer <REDACTED>'
  },
  body: JSON.stringify({
    model: 'oc/deepseek-v4-flash-free',
    messages: [{ role: 'user', content: 'Hello' }]
  })
});

const data = await response.json();
console.log(data.choices[0].message.content);
```

## 成本优化

Omniroute 提供的模型都是**完全免费**的，无需担心 API 调用成本。主要优势：

- 无速率限制（大部分模型）
- 无需注册账户
- 自动负载均衡
- 智能故障转移

## 更新维护

### 更新镜像

```bash
cd /Users/liu/Code/docker-service/omniroute
docker-compose pull
docker-compose up -d
```

### 数据备份

```bash
# 数据存储在 Docker volume 中
docker run --rm -v omniroute_omniroute_data:/data -v $(pwd):/backup alpine tar czf /backup/omniroute_backup.tar.gz /data
```

## 相关链接

- GitHub: https://github.com/diegofcornejo/omniroute
- Docker Hub: https://hub.docker.com/r/diegosouzapw/omniroute
- Cloudflare Tunnel: `/Users/liu/Code/docker-service/cloudflared/skill/SKILL.md`

## 嵌入式服务 (Embedded Services)

Omniroute 支持两个嵌入式服务，用于扩展功能：

### 服务概述

| 服务 | 端口 | 功能 | 状态 | 访问方式 |
|------|------|------|------|---------|
| **9Router** | 20130 | 智能路由引擎 | ✅ 运行中 | 本地 + 外网 |
| **CLIProxyAPI** | 8317 | CLI 工具代理 | ✅ 运行中 | 本地 + 外网（DNS传播中） |

### 外网访问地址

**9Router（内部服务，带数字2区分）:**
- 本地: `http://localhost:20130`
- 外网: `https://9router2.r9zbjcb.dpdns.org` ✅ 已生效

**CLIProxyAPI（内部服务）:**
- 本地: `http://localhost:8317`
- 外网: `https://cliproxy.r9zbjcb.dpdns.org` ⏳ DNS传播中（5-10分钟）

**注意：**
- `9router2` 域名带数字2，用于区分内部服务
- `cliproxy` 域名用于 CLIProxyAPI
- 这些是嵌入式服务，主要用于内部路由

### ⚠️ 安装区别说明

**9Router vs CLIProxyAPI：**

| 对比项 | 9Router | CLIProxyAPI |
|-------|---------|-------------|
| **类型** | Node.js 包 | 预编译二进制文件 |
| **安装来源** | npm registry | GitHub Releases |
| **网络要求** | ✅ npmjs.org（国内可访问） | ⚠️ github.com（需要代理） |
| **安装状态** | ✅ 已成功安装 | ✅ 已成功安装（使用代理） |

### ⚠️ Docker 环境重要区别

**网络访问方式区别：**

| 访问方式 | 地址 | 用途 | 认证 Cookie |
|---------|------|------|------------|
| 容器内部 | http://localhost:20128 | 容器内服务通信 | N/A |
| 宿主机本地 | http://localhost:20129 | 本地开发调试 | ✅ localhost 域名 |
| 外网访问 | https://omniroute.r9zbjcb.dpdns.org | 公网访问 | ✅ 外网域名 |

**关键注意：**
- ⚠️ **Cookie 不能跨域名**：在外网域名登录后，Cookie 不会在 localhost 生效
- ⚠️ **Dashboard 操作建议**：使用本地地址 `http://localhost:20129` 进行服务安装配置
- ⚠️ **CSP 安全策略**：外网域名可能有更严格的 CSP 限制

### 端口配置

已在 `docker-compose.yml` 中配置端口映射：

```yaml
ports:
  - "20129:20128"   # Omniroute 主服务
  - "20130:20130"   # 9Router embedded service
  - "8317:8317"     # CLIProxyAPI embedded service
```

### 安装嵌入式服务

#### 方法一：通过 Dashboard 安装（推荐）

**⚠️ 重要：使用本地 Dashboard 而非外网域名**

```bash
# ✅ 正确：使用本地 Dashboard
http://localhost:20129/login

# ❌ 错误：使用外网 Dashboard（认证 Cookie 不兼容）
# https://omniroute.r9zbjcb.dpdns.org/login
```

**安装步骤：**
1. 访问本地管理界面：http://localhost:20129/login
2. 使用密码 `CHANGEME` 登录（默认密码，首次登录后建议修改）
3. 进入 **Dashboard → Providers → Services**
4. 找到 **CLIProxyAPI**，点击 **Install** 按钮
5. 等待安装完成（约 1-2 分钟）
6. 启用 **Auto-start** 让服务自动启动

**为什么不能用外网 Dashboard？**
- Dashboard 登录后的 Cookie 绑定到特定域名
- 外网域名的 Cookie 无法在 localhost API 调用中使用
- 导致 Install 按钮点击无响应（401 认证失败）

#### 方法二：手动安装

**安装 9Router**:
```bash
# 进入容器
docker exec -it omniroute sh

# 安装 9Router
npm install --prefix /app/data/services/9router 9router@latest
```

**安装 CLIProxyAPI**:
```bash
# CLIProxyAPI 需要通过 Dashboard 安装
# 它会从 GitHub Releases 下载二进制文件
```

### 数据持久化

所有服务数据已持久化到本地 `./data` 目录：

```
./data/
├── storage.sqlite          # 主数据库
├── services/
│   ├── 9router/           # 9Router 服务
│   │   ├── node_modules/  # 依赖包 (~500MB)
│   │   └── package.json
│   └── cliproxy/          # CLIProxyAPI 配置
├── bin/                   # CLIProxyAPI 二进制文件
│   └── cliproxyapi
└── db_backups/           # 数据库备份
```

### 启用 Auto-start

安装服务后，可以在 Dashboard 中启用自动启动：

1. 进入 **Dashboard → Providers → Services**
2. 找到对应服务，点击 **Auto-start** 开关
3. 服务会在 Omniroute 启动时自动运行

### 验证服务状态

```bash
# 检查端口监听状态
docker exec omniroute node -e "const net = require('net'); [20130, 8317].forEach(p => { const s = net.createServer(); s.once('error', e => console.log('Port ' + p + ': ' + e.code)); s.once('listening', () => { console.log('Port ' + p + ': available'); s.close(); }); s.listen(p); });"

# 查看 9Router 日志
docker logs omniroute 2>&1 | grep -i "9router"

# 查看 CLIProxyAPI 日志
docker logs omniroute 2>&1 | grep -i "cliproxy"
```

### 常见问题

#### 1. 9Router 安装后显示 "unknown"

**原因**: 服务未启动或数据库未同步

**解决方法**:
```bash
# 重启容器
cd /Users/liu/Code/docker-service/omniroute
docker-compose restart

# 或通过 Dashboard 重启服务
```

#### 2. CLIProxyAPI 配置和启动

**已成功安装并运行：**

CLIProxyAPI v7.2.15 已通过代理下载并安装完成：
- 版本: v7.2.15
- 路径: `/app/data/bin/cliproxyapi`
- 端口: 8317
- 状态: ✅ 运行中
- 持久化: ✅ 已保存到 `./data/bin/`

**⚠️ Dashboard 启动问题：**

**问题原因：**
- Dashboard 启动按钮需要认证
- 外网访问时 CSP 策略阻止脚本
- 无法从外网调用 `/api/services/cliproxy/start`

**解决方案：手动启动服务**
```bash
# 方式 1：手动启动
docker exec -d omniroute /app/data/bin/cliproxyapi --config /app/data/services/cliproxy/config.yaml

# 方式 2：使用本地 Dashboard（推荐）
# 访问 http://localhost:20129/dashboard/providers/services
# 使用本地地址避免跨域和 CSP 问题
```

**配置文件：**

位于 `/app/data/services/cliproxy/config.yaml`：
```yaml
# 绑定到所有接口（支持外部访问）
host: ""
port: 8317

# 允许远程管理
remote-management:
  allow-remote: true
```

**API 测试：**
```bash
# 本地测试
curl http://localhost:8317/v1/models

# 外网测试（需要 DNS 传播）
curl https://cliproxy.r9zbjcb.dpdns.org/v1/models
```

**解决方法 B - 检查网络**:
```bash
# 测试容器网络连接
docker exec omniroute wget -O- https://github.com 2>&1 | head -5

# 如果网络不通，检查 DNS
docker exec omniroute cat /etc/resolv.conf
```

**解决方法 C - 查看详细错误**:
```bash
# 实时查看安装日志
docker logs -f omniroute 2>&1 | grep -i "cliproxy\|install"

# 测试 API 端点
curl -X POST http://localhost:20129/api/services/cliproxy/install \
  -H "Content-Type: application/json" \
  -d '{"version":"latest"}'
```

**解决方法 D - 运行诊断脚本**:
```bash
cd /Users/liu/Code/docker-service/omniroute
./diagnose-cliproxy.sh
```

#### 3. 端口冲突

**检查端口占用**:
```bash
lsof -i :20130
lsof -i :8317
```

**修改端口**: 编辑 `docker-compose.yml` 中的端口映射

#### 4. 服务重启后数据丢失

**确认持久化挂载**:
```bash
# 检查 docker-compose.yml 中是否有
volumes:
  - ./data:/app/data
```

**验证本地数据**:
```bash
ls -la /Users/liu/Code/docker-service/omniroute/data/services/
```

### 服务管理命令

```bash
# 启动服务
docker-compose up -d

# 停止服务
docker-compose down

# 重启服务
docker-compose restart

# 查看日志
docker logs -f omniroute

# 进入容器调试
docker exec -it omniroute sh

# 清理并重建
docker-compose down -v
docker-compose up -d
```

### 资源需求

| 服务 | 磁盘空间 | 内存占用 | CPU 使用 |
|------|---------|---------|---------|
| 9Router | ~500MB | ~50MB | 低 |
| CLIProxyAPI | ~100MB | ~30MB | 低 |
| **总计** | ~600MB | ~80MB | - |

### 注意事项

1. **首次安装**: 9Router 需要下载约 500MB 的 node_modules，请耐心等待
2. **网络要求**: CLIProxyAPI 需要从 GitHub Releases 下载二进制文件
3. **权限问题**: 如遇权限错误，执行 `chmod -R 777 ./data`
4. **健康检查**: 容器使用 Node.js 进行健康检查（而非 curl）
5. **默认密码**: 首次登录密码为 `CHANGEME`，建议修改
6. **⚠️ Dashboard 访问**: 必须使用本地地址 `http://localhost:20129`，而非外网域名
7. **⚠️ Cookie 隔离**: 外网域名和 localhost 的认证 Cookie 互不通用

## 常见警告说明

### 1. OAuth 集成未配置警告

**警告信息：**
```
Qoder OAuth is experimental and disabled by default
The following OAuth integrations are not configured
```

**说明：**
- ✅ 这是**正常提示**，不影响核心功能
- ✅ 这些是**可选功能**，仅用于第三方 OAuth 登录
- ✅ 可以安全忽略

**如需配置（可选）：**
```yaml
environment:
  QODER_OAUTH_CLIENT_ID: "your_client_id"
  QODER_OAUTH_CLIENT_SECRET: "<your_client_secret>"
```

### 2. Local CLI Runtime 未安装警告

**警告信息：**
```
Local CLI runtime is not installed
```

**说明：**
- ✅ Docker 部署**不需要** CLI runtime
- ✅ 所有功能通过 **API** 和 **Dashboard** 使用
- ✅ CLI 工具仅用于本地开发环境

**解决方案：**
- **推荐**：忽略警告，使用 API/Dashboard
- **可选**：在宿主机安装 CLI `npm install -g omniroute`

### 3. 容器健康检查显示 unhealthy

**原因：**
- 容器内没有 `curl` 命令
- 健康检查脚本无法执行

**影响：**
- ✅ **不影响**服务实际运行
- ✅ 所有 API 和功能正常工作

**验证服务正常：**
```bash
curl http://localhost:20129/v1/models
```

## Docker 网络架构说明

### 三层网络访问

```
┌─────────────────────────────────────────┐
│  外网用户                                │
│  https://omniroute.r9zbjcb.dpdns.org   │
└──────────────┬──────────────────────────┘
               │ Cloudflare Tunnel
               ▼
┌─────────────────────────────────────────┐
│  宿主机 (macOS)                          │
│  http://localhost:20129                 │
└──────────────┬──────────────────────────┘
               │ Docker Port Mapping (20129:20128)
               ▼
┌─────────────────────────────────────────┐
│  Docker 容器 (omniroute)                │
│  http://localhost:20128                 │
│  - 主服务: 20128                         │
│  - 9Router: 20130                       │
│  - CLIProxyAPI: 8317                    │
│  - EmbedWsProxy: 20131                  │
└─────────────────────────────────────────┘
```

### 端口映射关系

| 容器内端口 | 宿主机端口 | 外网访问 | 用途 |
|-----------|-----------|---------|------|
| 20128 | 20129 | https://omniroute.r9zbjcb.dpdns.org | 主服务 |
| 20130 | 20130 | ❌ 未暴露 | 9Router（仅本地） |
| 8317 | 8317 | ❌ 未暴露 | CLIProxyAPI（仅本地） |
| 20131 | - | ❌ 仅容器内 | EmbedWsProxy |

### 认证 Cookie 作用域

| Dashboard 地址 | Cookie 域名 | API 调用 | 是否生效 |
|---------------|------------|---------|---------|
| https://omniroute.r9zbjcb.dpdns.org | `.dpdns.org` | ✅ 同域名 | ✅ 生效 |
| http://localhost:20129 | `localhost` | ✅ 同域名 | ✅ 生效 |
| 外网 Dashboard → localhost API | `.dpdns.org` | `localhost` | ❌ **跨域失败** |

**结论：** 管理操作（安装服务、配置）必须使用 **本地 Dashboard**
