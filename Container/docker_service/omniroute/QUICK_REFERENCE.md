# Omniroute 快速参考卡片

## ⚠️ 重要：Dashboard 访问方式

```bash
# ✅ 管理操作（安装服务、配置）- 使用本地 Dashboard
http://localhost:20128/login

# ✅ API 使用（可通过外网访问）
https://omniroute.r9zbjcb.dpdns.org/v1/chat/completions

# ❌ 不要使用外网 Dashboard 进行管理操作
# https://omniroute.r9zbjcb.dpdns.org/login  ← Cookie 跨域问题
```

## 服务状态

| 服务 | 端口 | 状态 | 访问方式 |
|------|------|------|---------|
| **Omniroute 主服务** | 20129 | ✅ 运行中 | 外网 + 本地 |
| **9Router embedded** | 20130 | ❌ 已停（端口仍被 omniroute 映射，curl 无服务，2026-09-30 实测） | — |
| **CLIProxyAPI** | 8317 | ✅ 运行中（2026-09-30 实测 HTTP 200，仅环回） | http://127.0.0.1:8317 |

## 快速操作

### 安装 CLIProxyAPI

```bash
# 1. 访问本地 Dashboard
open http://localhost:20128/login

# 2. 登录
密码: [REDACTED — 见 gitignored 凭证层 / 本机密码库]

# 3. 进入 Dashboard → Providers → Services
# 4. 点击 CLIProxyAPI 的 Install 按钮
```

### 测试 API

```bash
# Omniroute 主服务（2026-09-29 核实：admin key 在 storage.sqlite api_keys 表；MASTER_KEY=[REDACTED] 无效，实测 401）
curl http://localhost:20129/v1/models \
  -H "Authorization: Bearer <REDACTED>"

# 9Router embedded（20130）：停（2026-09-30 实测 curl 000）；CLIProxyAPI（8317）：运行中，仅 127.0.0.1
```

### 查看日志

```bash
# 实时日志
docker logs -f omniroute

# 过滤特定服务
docker logs omniroute 2>&1 | grep -i "cliproxy\|9router"
```

## 故障排查

```bash
# 运行诊断
cd /Users/liu/Code/docker-service/omniroute
./diagnose-cliproxy.sh

# 检查端口
lsof -i :20128   # dashboard
lsof -i :20129   # API

# 重启服务
docker-compose restart
```

## 数据持久化

```
/app/data（Docker 命名卷 omniroute-data；宿主机 ./data 仅为旧副本不可靠）
├── storage.sqlite          # 主数据库（活跃，勿动）
├── db_backups/            # 每小时全量 pre-write 备份，DB_BACKUP_MAX_FILES=3 滚动保留（2026-09-30 起）
│                          # 历史备份归档：juicefs-fs:/archive/omniroute/db_backups（buzz-minio S3）
├── logs/  call_logs/     # 运行日志
└── services/  bin/       # CLIProxyAPI 等内嵌服务
```

## 管理密码

- **管理密码**: `[REDACTED — 见 gitignored 凭证层]`（2026-09-24 重设；库损坏重建后旧密码丢失，通过 PATCH /api/settings 冷启动设回）
- **Dashboard 端口**: 20128（20129 仅 API，30 嵌入式 9Router）
- **修改密码**: Dashboard → Settings → Security
- **MASTER_KEY**: `[REDACTED]`（环境变量，真实值见 gitignored stack.override.yml）
