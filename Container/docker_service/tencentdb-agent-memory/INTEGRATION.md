# Agent 接入 TencentDB Agent Memory

自有 Agent 通过 Gateway HTTP API 接入记忆能力。无需 MemoryProxy，直接调 API。

## 连接信息

| 项 | 值 |
|----|----|
| Gateway URL | `http://localhost:8420` |
| api_key | `<REDACTED>` |
| service_id | `default` |

每个请求需两个 header:

```
Authorization: Bearer <REDACTED>
x-tdai-service-id: default
```

## 核心 API

### 写对话 (L0)

```bash
curl -X POST http://localhost:8420/v3/conversation/add \
  -H "Authorization: Bearer <REDACTED>" \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{
    "session_key": "session-001",
    "messages": [
      {"role": "user", "content": "项目用 Rust 写的，部署在 K8s 上"},
      {"role": "assistant", "content": "了解，记下了"}
    ]
  }'
```

返回:

```json
{"code":0,"data":{"accepted_ids":["msg-xxx","msg-yyy"],"total_count":2}}
```

### 搜对话 (L0)

```bash
curl -X POST http://localhost:8420/v3/conversation/search \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"query":"Rust","limit":5}'
```

### 查对话历史 (L0)

```bash
curl -X POST http://localhost:8420/v3/conversation/query \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"session_key":"session-001","limit":10}'
```

### 搜原子记忆 (L1)

```bash
curl -X POST http://localhost:8420/v3/atomic/search \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"query":"部署","limit":5}'
```

### 读/写场景块 (L2)

```bash
# 列出
curl -X POST http://localhost:8420/v3/scenario/ls \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{}'

# 写入
curl -X POST http://localhost:8420/v3/scenario/write \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"key":"project-overview","content":"项目用 Rust，部署在 K8s"}'

# 读取
curl -X POST http://localhost:8420/v3/scenario/read \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"key":"project-overview"}'
```

### 读/写核心记忆 (L3 Persona)

```bash
# 读
curl -X POST http://localhost:8420/v3/core/read \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{}'

# 写
curl -X POST http://localhost:8420/v3/core/write \
  -H "Authorization: Bearer ..." \
  -H "x-tdai-service-id: default" \
  -H "Content-Type: application/json" \
  -d '{"content":"用户偏好 Rust + K8s 技术栈"}'
```

## 完整 API 表

### 数据面 (v3 = v2 双入口，count 仅 v3)

| 路径 | 说明 |
|------|------|
| `/v3/conversation/add` | 写对话 (L0) |
| `/v3/conversation/query` | 查对话历史 (L0) |
| `/v3/conversation/search` | 搜对话 (L0, BM25) |
| `/v3/conversation/delete` | 删对话 |
| `/v3/conversation/count` | 对话计数 |
| `/v3/atomic/update` | 写原子记忆 (L1) |
| `/v3/atomic/query` | 查原子记忆 (L1) |
| `/v3/atomic/search` | 搜原子记忆 (L1, BM25) |
| `/v3/atomic/delete` | 删原子记忆 |
| `/v3/atomic/count` | 原子记忆计数 |
| `/v3/scenario/ls` | 列场景块 (L2) |
| `/v3/scenario/read` | 读场景块 (L2) |
| `/v3/scenario/write` | 写场景块 (L2) |
| `/v3/scenario/rm` | 删场景块 |
| `/v3/scenario/count` | 场景块计数 |
| `/v3/core/read` | 读核心记忆 (L3 Persona) |
| `/v3/core/write` | 写核心记忆 (L3 Persona) |
| `/v3/core/count` | 核心记忆计数 |

### 元数据 (v3/meta)

| 路径 | 说明 |
|------|------|
| `/v3/meta/auth/verify` | 校验 user_key |
| `/v3/meta/user/create` | 创建用户 |
| `/v3/meta/user-key/create` | 创建 user_key |
| `/v3/meta/user-key/list` | 列 user_key |
| `/v3/meta/user-key/revoke` | 吊销 user_key |
| `/v3/meta/team/create` | 创建团队 |
| `/v3/meta/team/list` | 列团队 |
| `/v3/meta/team-member/add` | 加成员 |
| `/v3/meta/agent/create` | 创建 Agent |
| `/v3/meta/agent/list` | 列 Agent |
| `/v3/meta/task/create` | 创建任务 |
| `/v3/meta/asset/create` | 创建资产 |
| `/v3/meta/asset/list-accessible` | 列可访问资产 |
| `/v3/meta/acl/grant` | 授权 |
| `/v3/meta/acl/revoke` | 撤权 |

### 其他

| 路径 | 说明 |
|------|------|
| `GET /health` | 健康检查（无需认证） |
| `POST /v2/pipeline/status` | Pipeline 状态 |

## Agent 接入模式

### 模式 1: 对话记忆 (最简)

每轮对话结束后调 `/v3/conversation/add` 写入。下次对话前调 `/v3/conversation/search` 检索相关历史。

```python
import requests

GATEWAY = "http://localhost:8420"
HEADERS = {
    "Authorization": "Bearer <REDACTED>",
    "x-tdai-service-id": "default",
    "Content-Type": "application/json",
}

# 写入对话
requests.post(f"{GATEWAY}/v3/conversation/add", headers=HEADERS, json={
    "session_key": "chat-001",
    "messages": [
        {"role": "user", "content": user_input},
        {"role": "assistant", "content": assistant_reply},
    ],
})

# 检索相关历史
resp = requests.post(f"{GATEWAY}/v3/conversation/search", headers=HEADERS, json={
    "query": user_input,
    "limit": 5,
})
context = "\n".join(m["content"] for m in resp.json()["data"]["messages"])
```

### 模式 2: 持久记忆 (L2 场景块)

把项目信息、用户偏好等写入场景块，跨会话持久。

```python
# 写入项目信息
requests.post(f"{GATEWAY}/v3/scenario/write", headers=HEADERS, json={
    "key": "project-stack",
    "content": "后端 Rust + Axum，数据库 PostgreSQL，部署 K8s",
})

# 下次会话读取
resp = requests.post(f"{GATEWAY}/v3/scenario/read", headers=HEADERS, json={
    "key": "project-stack",
})
context = resp.json()["data"]["content"]
```

### 模式 3: 用户画像 (L3)

长期用户偏好写入 core。

```python
# 写入用户画像
requests.post(f"{GATEWAY}/v3/core/write", headers=HEADERS, json={
    "content": "用户偏好简洁代码，喜欢 Rust，不用 Java",
})

# 读取注入 system prompt
resp = requests.post(f"{GATEWAY}/v3/core/read", headers=HEADERS, json={})
persona = resp.json()["data"]["content"]
```

## 已知限制

**Embedding 未配置** — `recall.strategy: "hybrid"` 需 EmbeddingService 但当前 `embedding.provider: "none"`。

影响:
- `/v3/conversation/search` 和 `/v3/atomic/search` 走 BM25 关键词匹配（可用，中文分词 jieba）
- 语义相似度搜索不可用
- L0→L1 pipeline 的 LLM 提取需 LLM 可达（当前 `sk-9router` 可能无效）

修复: 编辑 `config/tdai-gateway.yaml`:

```yaml
memory:
  embedding:
    provider: "openai"
    baseUrl: "https://9router.r9zbjcb.dpdns.org/v1"
    apiKey: "${TDAI_LLM_API_KEY}"
    model: "text-embedding-3-small"
    dimensions: 1536
```

或改纯关键词: `recall.strategy: "keyword"`。

## Panel 管理

http://memory-hub.r9zbjcb.dpdns.org — 管理团队、Agent、资产、权限。

user_key: `<REDACTED>`
