---
name: web-search-calling
version: 1.0.0
description: web_search 工具的调用规范，说明必填参数、可选参数、常见错误及正确调用示例，避免空参数调用导致校验失败
keywords: ["web-search", "tool-calling", "query", "search-syntax"]
trigger_words: ["web_search", "搜索", "联网搜索", "query 缺失", "空参数调用"]
tags: ["tool", "search", "calling"]
---

# web_search 调用规范

`web_search` 用于获取知识截止日期之后的实时信息。调用必须携带正确参数，否则触发工具校验错误。

## 参数说明

| 参数 | 类型 | 必填 | 说明 |
|------|------|------|------|
| `query` | string | 是 | 搜索关键词，支持 Google 语法 |
| `i` | string | 建议 | 意图描述（concise intent），辅助识别调用目的 |
| `num_search_results` | number | 否 | 搜索结果数量 |
| `limit` | number | 否 | 结果条数上限 |
| `max_tokens` | number | 否 | 返回内容最大 token |
| `recency` | string | 否 | 时间范围：`day` / `week` / `month` / `year` |
| `temperature` | number | 否 | 采样温度 |

## 常见错误

### 1. 空参数调用

```json
{}
```

错误信息：

```
Validation failed for tool "web_search":
  - query: query must be a string (was missing)
Received arguments: {}
```

原因：`query` 必填，空参数对象缺少该字段。校验器正确拒绝，非 bug。

### 2. query 传非字符串

```json
{"query": 123}
```

错误信息：`query must be a string`。

## 正确调用示例

### 最小调用

```json
{"query": "oh-my-o pen opencode skill 格式", "i": "查 skill 规范"}
```

### 带可选参数

```json
{
  "query": "OpenAI-compatible API pagination site:docs.example.com",
  "i": "查 API 分页约束",
  "recency": "month",
  "num_search_results": 5
}
```

## query 语法

`query` 支持标准 Google 风格操作符：

| 操作符 | 示例 | 作用 |
|--------|------|------|
| `site:` / `-site:` | `site:github.com` | 限定/排除站点 |
| `"精确短语"` | `"exact phrase"` | 完全匹配 |
| `-term` | `-deprecated` | 排除词 |
| `OR` | `skill OR prompt` | 或 |
| `intitle:` | `intitle:changelog` | 标题限定 |
| `inurl:` | `inurl:docs` | URL 限定 |
| `filetype:` | `filetype:pdf` | 文件类型 |
| `after:` / `before:` | `after:2025-01-01` | 日期范围（`YYYY-MM-DD`） |

## 规则

- 优先用 `read` 读已知 URL，`web_search` 只用于程序性无法访问的内容。
- 关键论断用多个独立来源交叉验证。
- 引用来源时在最终回复附链接。
- 约束匹配不到结果时，放宽约束并说明，不要返回零结果。

## 相关文档

- `AGENTS.md` - 工作区规则
- `skill://no-env-var-compose` - Compose 配置规范

---

**最后更新**: 2026-08-31
**维护**: Docker Service Workspace