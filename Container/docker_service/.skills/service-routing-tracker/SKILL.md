---
name: service-routing-tracker
version: 1.0.0
description: 追踪服务容器、Cloudflare Tunnel 路由的关联关系，排查服务状态和配置问题
keywords: ["docker", "cloudflared", "routing", "service-removal"]
trigger_words: ["服务路由追踪", "删除服务", "容器监控", "路由查询", "监控检查", "服务关联"]
tags: ["infrastructure", "monitoring", "routing"]
---

# 服务路由追踪

追踪 Docker 容器、Cloudflare Tunnel 路由两层关联关系。

## 核心关系

Docker Service Workspace 中每个公网服务涉及两层：

1. **Docker 容器** - 本地服务运行环境 (`docker ps`, `docker-compose.yml`)
2. **Cloudflare Tunnel 路由** - 公网访问入口 (`cloudflared/config.yml` ingress 规则)

移除服务时需清理全部两层，否则产生残留配置。
（Uptime Kuma 已于 2026-10-08 删除，不再有监控层）

## 快速查询

### 按公网域名反向查询

```bash
# ① 查 cloudflared 路由 → 本地端口
grep -n "SERVICE.r9zbjcb.dpdns.org" cloudflared/config.yml

# ② 根据端口查本地容器
docker ps | grep ":PORT"
```

### 按容器反向查询

```bash
# ① 找配置文件
find . -name "docker-compose.yml" -exec grep -l "CONTAINER_NAME" {} \;

# ② 查暴露的本地端口
docker inspect CONTAINER_NAME --format '{{json .NetworkSettings.Ports}}'

# ③ 在 cloudflared 查路由
grep -n ":PORT" cloudflared/config.yml
```

## 移除服务完整清单

删除某服务必须按顺序清理两层：

### 步骤 1: 停止并删除容器

```bash
# 方式 A: 有 docker-compose.yml
cd SERVICE_DIR && docker compose down -v

# 方式 B: 直接停止
docker stop CONTAINER_NAME && docker rm CONTAINER_NAME
```

### 步骤 2: 从 cloudflared/config.yml 删除路由

```bash
# 定位行号（可能多条）
grep -n "SERVICE.r9zbjcb.dpdns.org" cloudflared/config.yml

# 编辑删除 ingress 规则，滚动重载（禁止直接 restart）
cd cloudflared && ./reload.sh
```

### 步骤 3: 删除源代码目录

```bash
rm -rf /Users/liu/Code/docker-service/SERVICE_DIR
```

## 实际案例

### agentteams（多个公网域名）

| 域名 | 本地端口 | 容器 |
|------|---------|------|
| `agentteams.r9zbjcb.dpdns.org` | 18088 | agentteams-controller |
| `matrix.r9zbjcb.dpdns.org` | 18088 + 6167 | agentteams-controller |
| `higress.r9zbjcb.dpdns.org` | 18082 | agentteams-controller |

**关键点**: cloudflared 中有 **4 条 ingress 规则**（不是 1 条）指向同一容器的不同端口。删除时需全部清理。

### paseo（共用 nginx）

- 域名: `paseo.r9zbjcb.dpdns.org`
- 本地端口: 9094 (shared-nginx)
- 容器: `paseo` + `paseo-cli`

**关键点**: 端口 9094 是共用 nginx，删 paseo 容器但保留端口；只删 cloudflared 路由。

## 验证清单

服务上线或修改后验证：

```bash
# 1. 容器运行状态
docker ps --filter "name=SERVICE"

# 2. cloudflared 规则生效
curl -I https://SERVICE.r9zbjcb.dpdns.org

# 3. 无孤立端口
docker ps --format '{{.Ports}}'
```

## 常见问题

**Q: cloudflared 改了但公网访问还是旧的?**
- 用 `cloudflared/reload.sh` 滚动重载，禁止直接 restart。

**Q: 服务有多个 compose 文件?**
- 查 `docker ps` 确认所有相关容器已停止。

**Q: 共用 nginx (9094, 9092, 9093) 的服务怎么清理?**
- 只删 cloudflared 路由，不删容器。

## 文件位置速查

```
/Users/liu/Code/docker-service/
├── cloudflared/
│   ├── config.yml              ← ingress 规则（改后走 reload.sh）
│   ├── credentials.json
│   └── cert.pem
├── .rules/
│   └── rules.md                ← 端口分配、配置记录
└── SERVICE_DIR/
    └── docker-compose.yml      ← 容器定义
```

## 命令速记

```bash
# 所有公网服务
grep -E "^\s+- hostname:" cloudflared/config.yml

# 运行中的容器
docker ps --format "{{.Names}}\t{{.Image}}\t{{.Ports}}" | sort

# 找某服务 compose
find . -name docker-compose.yml -exec grep -l "SERVICE_NAME" {} \;
```

## 相关文档

- `.rules/rules.md` - 端口分配、服务配置记录
- `cloudflared/config.yml` - Cloudflare Tunnel ingress
- `skill://nacos-skill-upload` - 技能上传到 Nacos

---

**最后更新**: 2026-10-08  
**维护**: Docker Service Workspace
