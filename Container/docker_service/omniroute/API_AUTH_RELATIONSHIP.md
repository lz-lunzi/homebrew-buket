# OmniRoute API 操作验证 ↔ 本地配置关系分析

## 现状诊断

### 1. 密钥体系分离（Key Systems）

#### A. Dashboard 登录凭证（UI Authentication）
- **存储位置**: `./data/storage.sqlite` → `key_value` 表 → `password` 键
- **密码格式**: bcrypt 哈希 `[REDACTED — 完整 bcrypt 值见 gitignored 凭证层]`
- **环境变量**: `MASTER_KEY=[REDACTED]` (docker-compose.yml, 仅初始默认值；真实值见 gitignored stack.override.yml)
- **登录需求**: `requireLogin=true` (已启用)
- **当前状态**: ✅ 本地 `http://localhost:20129/login` 工作; ✅ 外网 `https://omniroute.r9zbjcb.dpdns.org/login` 也工作（已验证）

#### B. API 认证密钥（Programmatic Access）
- **存储位置**: `./data/storage.sqlite` → `api_keys` 表 (2 rows)
- **密钥 1** (用户/测试):
  - Name: `刘星星`
  - Key: `<REDACTED>`
  - Scopes: `["self:usage"]`
  - Created: 2026-06-17
  
- **密钥 2** (管理员):
  - Name: `admin`
  - Key: `<REDACTED>`
  - Scopes: `["manage","self:usage","self:account-quota"]`
  - Created: 2026-06-17
  - Last used: 2026-08-25 (今天)

#### C. 您提供的凭证（Dashboard 登录）✅ 已验证
```
密码: [REDACTED]
```
- **验证状态**: ✅ **正确**，完全匹配数据库中的 bcrypt 哈希
- **用途**: Dashboard 初始登录 (MASTER_KEY)
- **访问**: `http://localhost:20129/login` 输入任意用户名 + 此密码
- **权限**: 完全访问，等同于管理员

---

## 2. 认证跨域问题详解

### 问题根源：Cookie 绑定到域名

| 场景 | Dashboard URL | Cookie 域 | API 工作? | 原因 |
|------|---------------|-----------|---------|------|
| 本地开发 | `http://localhost:20129` | `localhost` | ✅ 是 | 同源 |
| 外网访问 | `https://omniroute.r9zbjcb.dpdns.org` | `omniroute.r9zbjcb.dpdns.org` | ✅ 是 | 同源 |
| **跨域问题** | 外网登录 → 本地 API 调用 | Cookie 绑到 `.dpdns.org` 域 | ❌ 否 | Cookie 拒绝跨域 |

**示例**:
```bash
# ✅ 可行：使用本地 Dashboard + 本地 API
1. 访问 http://localhost:20129/login (设置 localhost domain cookie)
2. curl -H "Cookie: ..." http://localhost:20129/api/services/cliproxy/start

# ❌ 不工作：使用外网 Dashboard + 本地 API（401 Unauthorized）
1. 访问 https://omniroute.r9zbjcb.dpdns.org/login (设置 .dpdns.org domain cookie)
2. curl -H "Cookie: ..." http://localhost:20129/api/services/... ← Cookie 被浏览器/curl 拒绝
```

---

## 3. 构建 API 操作流程

### 路由链条：构建请求 → 验证 → 执行

```
┌─────────────────────────────────────────────────────────────┐
│                   构建 API 操作                               │
└─────────────────────────────────────────────────────────────┘

1️⃣  识别端点
    ├─ 本地: http://localhost:20129/api/services/cliproxy/start
    ├─ 外网: https://omniroute.r9zbjcb.dpdns.org/api/services/cliproxy/start
    └─ 嵌入服务直接端口: http://localhost:8317/v1/models

2️⃣  准备认证凭证
    ├─ Dashboard UI 操作（有状态）:
    │  └─ 需要登录 Cookie + CSRF Token
    │
    └─ API 操作（无状态）:
       ├─ 方式 A: API Key Header
       │  └─ Authorization: Bearer <API_KEY>
       │
       └─ 方式 B: Cookie 认证（仅 Dashboard JSON API）
          └─ Set-Cookie: session=...; Domain=localhost

3️⃣  发送请求
    ├─ GET /v1/models → 需要 API Key (无状态)
    ├─ POST /api/services/*/start → 需要 Cookie 或 API Key (有状态)
    └─ POST /api/services/cliproxy/install → 需要管理员权限

4️⃣  验证流程
    ├─ API Key 验证:
    │  ├─ 查询 api_keys 表
    │  ├─ 检查 is_active=1
    │  ├─ 检查 scopes 权限
    │  └─ 允许请求 ✅
    │
    └─ Cookie 验证:
       ├─ 查询 session_id（可能在 key_value 表）
       ├─ 验证 Domain 匹配 ← 跨域失败在此！
       └─ 允许请求 ✅/❌

5️⃣  执行操作
    └─ 修改 key_value / services / 启动进程
```

---

## 4. 本地配置与构建 API 的绑定

### 数据流向：环境变量 → Docker 容器 → SQLite 数据库 → API 响应

```
┌──────────────────────────┐
│ .env (host)              │
├──────────────────────────┤
│ MASTER_KEY=[REDACTED]     │
│ REQUIRE_API_KEY=true     │
│ API_PORT=20129           │
│ DASHBOARD_PORT=20128     │
└──────────┬───────────────┘
           │
           ▼
┌──────────────────────────────────────┐
│ docker-compose.yml 注入              │
├──────────────────────────────────────┤
│ omniroute-base container             │
│ environment:                         │
│   - MASTER_KEY=[REDACTED]            │
│   - REQUIRE_API_KEY=true            │
│   - API_KEY=${API_KEY}              │
└──────────┬──────────────────────────┘
           │
           ▼
┌──────────────────────────────────────┐
│ OmniRoute App (Node.js)              │
│ /app/node_modules/omniroute/...     │
├──────────────────────────────────────┤
│ 1. 读取环境变量 MASTER_KEY           │
│ 2. 连接 SQLite                       │
│ 3. 初始化密码: MASTER_KEY → bcrypt   │
│ 4. 加载 API 密钥表                   │
│ 5. 启动 Dashboard (port 20128)       │
│ 6. 启动 API Gateway (port 20129)     │
└──────────┬──────────────────────────┘
           │
           ▼
┌──────────────────────────────────────┐
│ ./data/storage.sqlite                │
├──────────────────────────────────────┤
│ key_value:                           │
│   password=<bcrypt($2b$12$...)>     │
│   requireLogin=true                 │
│   MASTER_KEY_HASH=...               │
│                                      │
│ api_keys:                           │
│   id, key, scopes, is_active        │
│                                      │
│ provider_connections:               │
│   (构建 API 路由配置)                 │
│                                      │
│ call_logs:                          │
│   (API 调用日志)                     │
└──────────┬──────────────────────────┘
           │
           ▼
┌──────────────────────────────────────┐
│ API 请求响应                         │
├──────────────────────────────────────┤
│ GET /v1/models                       │
│ Response: [{ id, object, owned_by }] │
│                                      │
│ POST /api/services/cliproxy/start    │
│ Response: { success, status }        │
│                                      │
│ GET /login (Dashboard UI)            │
│ Response: HTML + Set-Cookie          │
└──────────────────────────────────────┘
```

---

## 5. 关键配置参数

### 环境变量影响 API 验证

| 参数 | 值 | 影响 |
|------|---|----|
| `REQUIRE_API_KEY` | `true` | API 调用必须附加 API Key，否则 401 |
| `MASTER_KEY` | `[REDACTED]` | Dashboard 初始登录密码（已被数据库密码覆盖） |
| `REQUIRE_API_KEY` | `false` | ⚠️ API 调用可无认证（安全风险） |
| `API_PORT` | `20129` | API Gateway 监听端口 |
| `API_HOST` | `0.0.0.0` | 允许所有接口访问（包括外网） |
| `LOG_LEVEL` | `info` | 控制日志详度 |

### 数据库表关键字段

| 表 | 字段 | 作用 |
|---|---|----|
| `api_keys` | `key` | 认证令牌 |
| `api_keys` | `scopes` | 权限级别 (`manage`, `self:usage`) |
| `api_keys` | `is_active` | 密钥是否启用 |
| `key_value` | `requireLogin` | 是否强制登录 |
| `key_value` | `password` | Dashboard bcrypt 密码 |

---

## 6. 现存凭证验证

### ✅ 已验证存在的凭证

```bash
# API 密钥 1 (普通用户，仅读取用法)
Authorization: Bearer <REDACTED>
Scope: self:usage
用例: curl -H "Authorization: Bearer sk-..." http://localhost:20129/v1/models

# API 密钥 2 (管理员，完全权限)
Authorization: Bearer <REDACTED>
Scope: manage, self:usage, self:account-quota
用例: curl -H "Authorization: Bearer sk-..." http://localhost:20129/api/services/cliproxy/start

密码: [REDACTED] (对应 MASTER_KEY)
访问: http://localhost:20129/login
```

### ✅ 您提供的凭证（已验证正确）

```
[REDACTED]
├─ 格式: cs-sk-* (非标准 omniroute API Key 格式)
├─ 用途: ✅ Dashboard 登录密码 (bcrypt 哈希匹配)
├─ 状态: ✅ 有效，完全匹配数据库中的 password 哈希
└─ 访问: http://localhost:20129/login
```

## 7. 推荐操作流程

### 场景 1：测试 API（无状态，推荐）
```bash
# 使用管理员 API 密钥
curl -H "Authorization: Bearer <REDACTED>" \
     http://localhost:20129/api/services/cliproxy/start

# 查看模型列表
curl -H "Authorization: Bearer <REDACTED>" \
     http://localhost:20129/v1/models
```

### 场景 2：使用 Dashboard（有状态，需要避免跨域）
```bash
# ✅ 正确：使用本地 Dashboard
http://localhost:20129/login
密码: [REDACTED] (实际生效，已通过 Dashboard 修改)

# 登录后 API 调用会自动携带 Cookie
# ❌ 错误：使用外网 Dashboard
https://omniroute.r9zbjcb.dpdns.org/login
# 登录成功，但 Cookie 绑定到 .dpdns.org 域，本地 API 无法使用
```

### 场景 3：外网访问 API
```bash
# 使用 API Key，不依赖 Cookie
curl -H "Authorization: Bearer <REDACTED>" \
     https://omniroute.r9zbjcb.dpdns.org/v1/models
```

---

## 8. 总结：API 操作验证与本地配置的关系

```
本地配置                API 操作验证           数据库存储
┌──────────────────┐   ┌──────────────────┐   ┌──────────────────┐
│ .env             │──▶│ 认证策略          │──▶│ storage.sqlite  │
├──────────────────┤   ├──────────────────┤   ├──────────────────┤
│ MASTER_KEY       │   │ 方式 1: API Key   │   │ api_keys         │
│ REQUIRE_API_KEY  │──▶│ (Header)         │──▶│ key_value        │
│ API_PORT         │   │                  │   │ audit_log        │
│ LOG_LEVEL        │   │ 方式 2: Cookie    │   │ call_logs        │
└──────────────────┘   │ (Domain-bound)   │   └──────────────────┘
                       │                  │
                       │ 验证链:           │
                       │ 1. 查询凭证表    │
                       │ 2. 检查权限      │
                       │ 3. 检查有效期    │
                       │ 4. 执行操作      │
                       │ 5. 记录日志      │
                       └──────────────────┘
```

**关键点**:
1. **环境变量** (`.env`) 只在容器启动时一次性注入，不动态生效
2. **API 密钥** 存储在 SQLite，修改需要重启容器或直接 SQL 更新
3. **Cookie 认证** 受域名绑定限制，跨域访问需用 API Key
4. **管理员权限** 需要 `scopes` 包含 `manage`
5. **构建 API** 调用必须附带有效凭证，否则返回 `401 Unauthorized`

---

## 快速检查清单

- [ ] API Key 存在且 `is_active=1`
- [ ] Scopes 包含所需权限（`manage` 用于安装服务）
- [ ] 请求正确添加 `Authorization: Bearer <KEY>` Header
- [ ] 访问本地 API 时不要使用外网 Dashboard Cookie
- [ ] 检查防火墙/代理是否阻止 port 20129
- [ ] 查看容器日志: `docker logs omniroute`
