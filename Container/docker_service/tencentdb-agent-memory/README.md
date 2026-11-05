# TencentDB Agent Memory — Docker Compose 部署

基于官方镜像 `agentmemory/memory-core` + `agentmemory/memory-hub` + `agentmemory/memory-proxy`，提供记忆 Gateway API、Web 管理面板与 LLM 请求代理。

上游仓库: https://github.com/TencentCloud/TencentDB-Agent-Memory

## 架构

上游三服务架构，本部署完整运行:

```
┌──────────────────────────────────────────────────────┐
│  memory-core  (tdai-memory-core)                     │
│  image: agentmemory/memory-core:latest               │
│  port: 8420 — Gateway API                             │
│                                                       │
│  ┌──────────┐  ┌──────────────┐  ┌────────────────┐  │
│  │ Gateway  │  │ TimerScanner │  │ PipelineWorker │  │
│  │ HTTP API │  │ 定时扫描      │  │ 竞争消费       │  │
│  └────┬─────┘  └──────┬───────┘  └───────┬────────┘  │
│       └───────────────┬┴─────────────────┘            │
│                 IStateBackend (Local)                  │
│       ┌────────────────┼─────────────────┐            │
│  ┌────▼──────┐   ┌──────▼──────┐   ┌──────▼────┐      │
│  │ TdaiCore  │   │ StorePool   │   │  SQLite   │      │
│  │ L0→L1→L2→L3│   │ 向量连接池  │   │ 向量+记录  │      │
│  └───────────┘   └─────────────┘   └───────────┘     │
└──────┬───────────────┬───────────────────┬───────────┘
       │               │                   │
       │ HTTP           │ HTTP              │ HTTP
       ▼               ▼                   ▼
┌──────────────────┐  ┌──────────────────────────────────┐
│  memory-hub      │  │  memory-proxy (tdai-memory-proxy) │
│  (tdai-memory-hub)│  │  image: agentmemory/memory-proxy │
│  port: 8125 Panel │  │  port: 8096 — LLM 请求代理        │
│  port: 8424 Know. │  │  · 透明代理 /v1/chat/completions  │
│  Web 管理面板      │  │  · 自动注入记忆/技能/知识          │
│                   │  │  · 鉴权 user_key → user_id        │
│                   │  │  · 会话初始化 (team/agent/task)   │
└──────────────────┘  └────────────┬───────────────────────┘
                                     │
                                     ▼
                              ┌──────────────┐
                              │  ai-gateway  │
                              │  :4001       │
                              └──────────────┘
```

编码 Agent (Claude Code / CodeBuddy / Hermes / OpenClaw) 把 base_url 指向 memory-proxy，零代码集成记忆能力。

## 四层记忆 + 四种资产

### 记忆层级 (L0→L3 Pipeline)

```
L0  对话原始记录 (Conversation)     ← 自动写入
L1  原子化结构记忆 (Atomic Memory)   ← LLM 提取 + 去重
L2  场景块 (Scene Blocks)            ← LLM 场景抽取
L3  用户画像 (Persona)               ← LLM 人格合成
```

### 记忆资产

| 资产 | 说明 | 存储位置 |
|------|------|----------|
| **Chat Memory** | 偏好、事实、决策、交互历史 | L0→L3 pipeline |
| **Skill** | 可复用技能（含版本、触发边界、执行步骤） | memory-hub 管理 |
| **Wiki** | 文档→结构化页面+链接图（产品文档/设计/运维手册） | Knowledge API (8424) |
| **CodeGraph** | 代码符号、文件、调用关系、影响路径 | Knowledge API (8424) |

### 权限模型

| 可见性 | 范围 |
|--------|------|
| `private` | 仅 Owner |
| `team` | 团队全员可见 |
| `restricted` | 精确 ACL (User/Role/Agent) |

角色: **System Admin**（全局，管用户/团队）→ **Team Admin**（团队管理者）→ **Member**（普通成员）。

## 快速开始

```bash
cd tencentdb-agent-memory
docker compose up -d
```

验证:

```bash
curl http://localhost:8420/health | python3 -m json.tool
```

## 访问

| 服务 | 公网 | 本地 |
|------|------|------|
| Panel UI | http://memory-hub.r9zbjcb.dpdns.org | http://localhost:8125 |
| Memory Proxy | http://memory-proxy.r9zbjcb.dpdns.org | http://localhost:8096 |
| Gateway API | — | http://localhost:8420 |

Panel 登录: 选择实例 `default` → 输入 `user_key`（格式 `sk-mem-…`）。

Agent 接入: base_url 指向 `http://memory-proxy.r9zbjcb.dpdns.org/proxy/default/v1/chat/completions`，apiKey 填 `user_key`。


## 鉴权

三层:

| 层 | Key 格式 | 用途 | 配置位置 |
|----|----------|------|----------|
| api_key | `cs-sk-…` | 实例间凭证（hub → core） | `docker-compose.yml` + `metadata-instances.json` |
| user_key | `sk-mem-…` | Panel 登录 + Proxy 鉴权 | Gateway `metadata.db` → `meta_user_keys` 表 |
| upstream LLM | `sk-…` | Proxy 转发上游 LLM | `config/memory-proxy.yaml` → `upstream.apiKey` |

Gateway Bearer gate 已关闭（本地部署模式，proxy 不发 Bearer）。
Panel 登录走 `POST /api/v1/meta/auth/verify`，header `X-Tdai-Service-Id` + `X-Tdai-User-Key`。
Proxy 鉴权: 客户端发 `Authorization: Bearer <user_key>` 或 `x-api-key: <user_key>`，proxy 转发 gateway auth/verify。

## 配置

| `docker-compose.yml` | 服务编排（镜像、端口、环境变量、healthcheck） |
| `config/tdai-gateway.yaml` | Gateway 运行配置（pipeline、recall、skill 等） |
| `config/memory-proxy.yaml` | Proxy 运行配置（upstream、auth、injection、sessionInit） |

### 关键环境变量

**memory-core:**

| 变量 | 说明 |
|------|------|
| `TDAI_GATEWAY_API_KEY` | Gateway Bearer api_key（`cs-sk-…`） |
| `TDAI_LLM_API_KEY` | LLM API Key |
| `TDAI_DATA_DIR` | 记忆数据存储目录 |

**memory-hub:**

| 变量 | 说明 |
|------|------|
| `REMOTE_INSTANCE_URL` | 指向 memory-core（`http://memory-core:8420`） |
| `REMOTE_INSTANCE_KEY` | 连接 core 的 api_key |
| `LLM_BASE_URL` | LLM API 地址 |
| `LLM_API_KEY` | LLM API Key |

LLM 地址: `http://host.docker.internal:4001/v1`（ai-gateway，LiteLLM 已于 2026-09-04 停用），模型 `auto`。Embedding 走 omniroute `host.docker.internal:20129`。

### 部署模式

上游支持两种模式，本部署使用 **standalone**:

| 模式 | 后端存储 | 状态后端 | 适用场景 |
|------|----------|----------|----------|
| **standalone** | SQLite + 本地文件 | 进程内 | 本地开发、单机、Docker 一体化 |
| **service** | TCVDB + COS | Redis（分布式锁+队列） | K8s 多副本、多租户 SaaS |

切换: 改 `TDAI_DEPLOY_MODE` 环境变量 + `deployMode` 配置项。

## 数据持久化

```
./data/
├── memory-core/
│   ├── vectors.db              # SQLite 向量库 (L0+L1)
│   ├── conversations/          # L0 对话原始 JSONL
│   ├── records/                # L1 结构化记忆
│   ├── scene_blocks/           # L2 场景块
│   ├── .metadata/              # manifest + checkpoint
│   ├── metadata/
│   │   └── tdai_metadata_default/
│   │       └── metadata.db     # 用户/团队/Key 元数据 (SQLite)
│   └── .backup/                # 自动备份
└── memory-hub/
    └── knowledge/
        └── knowledge.db        # 知识库 (Wiki/CodeGraph)
└── memory-proxy/
    └── proxy/                # SQLite 会话/注入状态
```

## Gateway API

| 方法 | 路径 | 说明 |
|------|------|------|
| `GET` | `/health` | 健康检查（无需认证） |
| `POST` | `/recall` | 记忆召回 |
| `POST` | `/capture` | 写入对话 |
| `POST` | `/search/memories` | L1 记忆搜索 |
| `POST` | `/search/conversations` | L0 对话搜索 |
| `POST` | `/session/end` | 结束会话 + flush pipeline |
| `POST` | `/v2/*` | v2 多租户 API（需 Bearer Token） |
| `POST` | `/api/v1/meta/auth/verify` | user_key 校验（Panel 登录） |
| `POST` | `/proxy/<spaceId>/v1/chat/completions` | OpenAI 兼容（Proxy，需 user_key） |
| `POST` | `/proxy/<spaceId>/v1/messages` | Anthropic Messages（Proxy，需 user_key） |
| `GET`  | `/health` (proxy:8096) | Proxy 健康检查 |

示例:

```bash
curl -X POST http://localhost:8420/recall \
  -H "Authorization: Bearer <REDACTED>" \
  -H "Content-Type: application/json" \
  -d '{"query":"测试","session_key":"s1"}'
```

Proxy 示例:

```bash
curl -X POST http://localhost:8096/proxy/default/v1/chat/completions \
  -H "Authorization: Bearer sk-mem-..." \
  -H "Content-Type: application/json" \
  -d '{"model":"auto","messages":[{"role":"user","content":"hi"}],"max_tokens":100}'
```

### Embedding 配置

语义检索走 omniroute → openrouter `text-embedding-3-small`（1536 dim）。

```yaml
memory:
  embedding:
    provider: "openai"
    baseUrl: "http://host.docker.internal:20129/v1"   # omniroute 直连
    apiKey: "<REDACTED>"
    model: "openrouter/openai/text-embedding-3-small"
    dimensions: 1536
  recall:
    strategy: "hybrid"    # FTS5 关键词 + 向量语义
    timeoutMs: 15000      # embedding 经 omniroute 较慢，需 ≥15s
```

LLM (L1 提取/Persona) 走 ai-gateway (`host.docker.internal:4001`)。

## 管理 user_key

user_key 存于 Gateway `metadata.db`，无 CLI 管理工具。直接操作 SQLite:

```bash
# 查看已有 Key
docker cp tdai-memory-core:/data/tdai-memory/metadata/tdai_metadata_default/metadata.db /tmp/m.db
sqlite3 /tmp/m.db "SELECT username, key_value, status FROM meta_users u JOIN meta_user_keys k ON u.user_id=k.user_id;"

# 插入新 user_key 后，重启 memory-core 刷新缓存:
docker compose restart memory-core
```

## 故障排查

```bash
# 日志
docker logs tdai-memory-core
docker logs tdai-memory-hub

# 健康状态
curl -s http://localhost:8420/health | python3 -m json.tool

# 进入容器调试
docker exec -it tdai-memory-core sh

# 重启
docker compose restart memory-core
docker compose restart memory-hub
```

### skill API 报 `disk I/O error` (code 50001)

2026-10-09 实例：`/v3/skill/list` 持续报 50001，但 vectors.db 文件完好（integrity_check ok、新连接同款 SQL 正常）。根因是 memory-core 长驻 SQLite 连接的 mmap 失效（OrbStack virtiofs 下宿主机侧对该文件的访问/活动会使容器内已映射页失效，后续查询报 SQLITE_IOERR）。

修复: `docker compose restart memory-core` 重建连接即可，数据无损（WAL 完好）。

预防: 不要在宿主机上直接用 `sqlite3` 打开 `data/memory-core/vectors.db`（只读也不行）；确需查看，先 `docker cp` 出来再查。本机备份脚本若扫描该文件，同样可能触发。

## 参考

- 上游仓库: https://github.com/TencentCloud/TencentDB-Agent-Memory
- 部署文档: https://github.com/TencentCloud/TencentDB-Agent-Memory/blob/main/INSTALL.md
- 路由配置: `cloudflared/config.yml`
