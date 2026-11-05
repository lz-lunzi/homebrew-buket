# OpenViking Agent 接入教程

## 概述

OpenViking 是一个为 AI Agent 设计的 Context Database，提供上下文管理、记忆存储、技能注册等功能。本教程介绍如何通过 HTTP API 接入 OpenViking Agent。

当前版本：**v0.4.20**（2026-09-15 升级，原 v0.4.17.1）

**部署地址：**
- 主服务：`https://openviking.r9zbjcb.dpdns.org`
- Bot API：`https://openviking.r9zbjcb.dpdns.org/bot/v1`

## 认证

OpenViking 使用 API Key 认证。通过 `X-API-Key` header 传递。

**注意：** root API key（`[REDACTED]`）不能访问 tenant-scoped 数据 API。需要使用 user/admin API key。

**当前 admin API key：**
```
<REDACTED>
```

## API 端点

### 1. 健康检查

```bash
GET /bot/v1/health
```

**响应示例：**
```json
{
  "status": "healthy",
  "version": "0.4.10",
  "timestamp": "2026-08-02T04:50:07.040836"
}
```

### 2. 聊天（非流式）

```bash
POST /bot/v1/chat
Content-Type: application/json
X-API-Key: <your-api-key>

{
  "message": "你好，你是谁？",
  "session_id": "可选，不传则自动创建",
  "stream": false,
  "user_id": "可选"
}
```

**响应示例：**
```json
{
  "session_id": "bce59fe4-e3b9-4499-a249-8a70fcb0532a",
  "response_id": "47f005e8ca4f48418c7ff1e555eaab86",
  "message": "我是 vikingbot，一个轻量级 AI 助手...",
  "events": [
    {
      "type": "response",
      "data": {
        "content": "我是 vikingbot...",
        "response_id": "47f005e8ca4f48418c7ff1e555eaab86"
      },
      "timestamp": "2026-08-02T04:50:11.765661"
    }
  ],
  "relevant_memories": null,
  "token_usage": {
    "prompt_tokens": 150,
    "completion_tokens": 80,
    "total_tokens": 230
  },
  "timestamp": "2026-08-02T04:50:11.765753"
}
```

### 3. 聊天（流式）

```bash
POST /bot/v1/chat/stream
Content-Type: application/json
X-API-Key: <your-api-key>

{
  "message": "讲个故事",
  "stream": true
}
```

**响应：** Server-Sent Events (SSE) 流，每个事件格式：
```
event: response
data: {"content": "...", "response_id": "..."}

event: content_delta
data: {"delta": "一段文本"}

event: reasoning
data: {"content": "思考过程..."}
```

### 4. 列出会话

```bash
GET /bot/v1/sessions
X-API-Key: <your-api-key>
```

**响应示例：**
```json
{
  "sessions": [
    {
      "id": "bce59fe4-e3b9-4499-a249-8a70fcb0532a",
      "created_at": "2026-08-02T04:50:11.765661",
      "last_active": "2026-08-02T04:50:19.469951",
      "message_count": 4
    }
  ],
  "total": 1
}
```

### 5. 会话详情

```bash
GET /bot/v1/sessions/{session_id}
X-API-Key: <your-api-key>
```

**响应示例：**
```json
{
  "session": {
    "id": "bce59fe4-e3b9-4499-a249-8a70fcb0532a",
    "created_at": "2026-08-02T04:50:11.765661",
    "last_active": "2026-08-02T04:50:19.469951",
    "message_count": 4
  },
  "messages": [
    {
      "role": "user",
      "content": "你好，你是谁？",
      "timestamp": "2026-08-02T04:50:11.765661"
    },
    {
      "role": "assistant",
      "content": "我是 vikingbot...",
      "timestamp": "2026-08-02T04:50:11.765753"
    }
  ]
}
```

### 6. 提交反馈

```bash
POST /bot/v1/feedback
Content-Type: application/json
X-API-Key: <your-api-key>

{
  "response_id": "47f005e8ca4f48418c7ff1e555eaab86",
  "session_id": "bce59fe4-e3b9-4499-a249-8a70fcb0532a",
  "feedback_type": "thumb_up",  // thumb_up | thumb_down | rating
  "feedback_score": 0.9,  // rating 类型必填
  "feedback_reason": "helpful",
  "feedback_text": "回答很准确"
}
```

## 完整示例

### curl 示例

```bash
# 健康检查
curl -X GET https://openviking.r9zbjcb.dpdns.org/bot/v1/health

# 聊天
curl -X POST https://openviking.r9zbjcb.dpdns.org/bot/v1/chat \
  -H "X-API-Key: <REDACTED>" \
  -H "Content-Type: application/json" \
  -d '{"message": "你好"}'

# 带 session 的多轮对话
SESSION_ID="bce59fe4-e3b9-4499-a249-8a70fcb0532a"
curl -X POST https://openviking.r9zbjcb.dpdns.org/bot/v1/chat \
  -H "X-API-Key: <REDACTED>" \
  -H "Content-Type: application/json" \
  -d "{\"message\": \"刚才我问了什么？\", \"session_id\": \"$SESSION_ID\"}"
```

### Python 示例

```python
import requests
import json

BASE_URL = "https://openviking.r9zbjcb.dpdns.org"
API_KEY = "<REDACTED>"
HEADERS = {
    "X-API-Key": API_KEY,
    "Content-Type": "application/json"
}

def chat(message, session_id=None):
    """发送聊天消息"""
    payload = {"message": message}
    if session_id:
        payload["session_id"] = session_id
    
    response = requests.post(
        f"{BASE_URL}/bot/v1/chat",
        headers=HEADERS,
        json=payload,
        timeout=30
    )
    return response.json()

def list_sessions():
    """列出所有会话"""
    response = requests.get(
        f"{BASE_URL}/bot/v1/sessions",
        headers=HEADERS,
        timeout=10
    )
    return response.json()

def get_session(session_id):
    """获取会话详情"""
    response = requests.get(
        f"{BASE_URL}/bot/v1/sessions/{session_id}",
        headers=HEADERS,
        timeout=10
    )
    return response.json()

# 使用示例
if __name__ == "__main__":
    # 1. 健康检查
    health = requests.get(f"{BASE_URL}/bot/v1/health").json()
    print(f"服务状态: {health['status']}")
    
    # 2. 第一轮对话
    result = chat("你好，你是谁？")
    print(f"Session ID: {result['session_id']}")
    print(f"回复: {result['message']}")
    
    # 3. 多轮对话
    session_id = result['session_id']
    result2 = chat("刚才我问了什么？", session_id=session_id)
    print(f"多轮回复: {result2['message']}")
    
    # 4. 查看会话历史
    session = get_session(session_id)
    print(f"\n会话历史 ({len(session['messages'])} 条消息):")
    for msg in session['messages']:
        print(f"  [{msg['role']}] {msg['content'][:50]}...")
```

## 高级功能

### 1. 流式响应

```python
import requests

def chat_stream(message):
    """流式聊天"""
    response = requests.post(
        f"{BASE_URL}/bot/v1/chat/stream",
        headers=HEADERS,
        json={"message": message, "stream": True},
        stream=True,
        timeout=60
    )
    
    for line in response.iter_lines():
        if line:
            line = line.decode('utf-8')
            if line.startswith('data: '):
                data = json.loads(line[6:])
                if data.get('event') == 'content_delta':
                    print(data['data']['delta'], end='', flush=True)
                elif data.get('event') == 'response':
                    print(f"\n[完成] response_id: {data['data']['response_id']}")

chat_stream("讲个故事")
```

### 2. 提交反馈

```python
def submit_feedback(response_id, session_id, feedback_type="thumb_up", feedback_text=None):
    """提交反馈"""
    payload = {
        "response_id": response_id,
        "session_id": session_id,
        "feedback_type": feedback_type
    }
    if feedback_text:
        payload["feedback_text"] = feedback_text
    
    response = requests.post(
        f"{BASE_URL}/bot/v1/feedback",
        headers=HEADERS,
        json=payload,
        timeout=10
    )
    return response.json()

# 使用
result = chat("你好")
feedback = submit_feedback(
    result['response_id'],
    result['session_id'],
    feedback_type="thumb_up",
    feedback_text="回答很准确"
)
print(f"反馈已提交: {feedback['accepted']}")
```

## 注意事项

1. **API Key 安全**：不要在客户端代码中硬编码 API key，使用环境变量或配置文件。

2. **Session 管理**：
   - 不传 `session_id` 会自动创建新会话
   - 传 `session_id` 可继续多轮对话
   - 定期清理不用的 session 以节省存储

3. **错误处理**：
   - 检查响应中的 `status` 字段
   - 处理 `error` 对象中的 `code` 和 `message`
   - 常见错误：`UNAUTHENTICATED`（API key 无效）、`PERMISSION_DENIED`（权限不足）

4. **速率限制**：当前未配置速率限制，但建议控制请求频率，避免过载。

5. **LLM 模型**：VLM/bot 走 ai-gateway（`host.docker.internal:4001`，上游远端 9router），模型 `lingzhi/deepseek-v4-flash`，见 `data/ov.conf` 的 `vlm` 与 `bot.agents`。

6. **v0.4.20 变更**（2026-09-15）：
   - Compile 任务管理移入 OpenViking：创建 `POST /api/v1/compile`，查询/取消 `/api/v1/tasks/{task_id}`（`/cancel` 子路径）。旧 `/bot/v1/compile` 已停用。CLI `ov compile` 移除 `--wait/--timeout/--reason`（改 `--instruction`），返回 `task_id` 后轮询
   - 记忆抽取默认协议改为受限 Python DSL（`memory.extraction_output_format` 默认 `python`）
   - 本实例已启用：`memory.session_skill_extraction_enabled`、`memory.link_enabled`、`encryption.api_key_hashing`（API key 只存 Argon2id 哈希，`ov admin list-users` 不再显示完整 key，明文 key 以本地脚本/配置为准）
   - Git 技能服务端导入：`POST /api/v1/skills` 支持 Git URL，后续 `ov skills update` 可从来源更新

项目提供了测试脚本 `test_agent.py`，可直接运行验证接入：

```bash
cd /Users/liu/Code/docker-service/openviking
python3 test_agent.py
```

## 参考资源

- OpenViking 官方文档：https://www.openviking.ai/docs
- GitHub 仓库：https://github.com/volcengine/openviking
- 本地部署指南：`data/viking/default/resources/README/Quick_Start/Local_Deployment/`
