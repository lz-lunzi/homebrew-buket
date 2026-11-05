# Docker Swarm Stack 配置规则（2026-10-13 起强制 swarm-only）

## 目录结构规则
- 每个服务独立目录，唯一编排文件 = `stack.yml`（Swarm stack 格式，**禁止 docker-compose.yml**，除白名单外）
- 禁止 Docker 命名卷（named volumes）与匿名卷；持久数据一律 bind mount。swarm 栈写绝对路径 `/docker-data/jfs-ol/<service>/...`（本地盘三类例外见 `AGENTS.md` 黑名单 #9 / 白名单「本地盘数据例外」）；旧 compose 时代的 `./data` 相对写法仅适用于白名单 compose 文件，不再用于新增服务
- 例外: 纯静态配置文件可单文件 `:ro` 挂载（如 `./nginx.conf:/etc/nginx/nginx.conf:ro`）
- 不使用 .env 文件、不使用 `${VAR}` 环境变量插值、不使用 `env_file`；非敏感配置明文写入 `stack.yml`，真实凭证放 gitignored 的 `stack.override.yml`（stack.sh 渲染时自动合并，2026-10-08 起仓库公开、凭证一律不入库）

## 环境变量格式
使用数组格式（仅在 `stack.yml` 中定义非敏感配置，敏感值留空由 override 注入）:
```yaml
environment:
  - KEY=value
  - KEY2=value2
```

## 服务配置规范（Swarm 格式）
- 必须包含 `container_name`
- 必须包含 `restart: unless-stopped`（在 `deploy.restart_policy` 或服务级均可）
- 数据库服务必须包含 `healthcheck`
- 依赖服务使用 `depends_on` + `condition: service_healthy`
- **Swarm 专用字段**（`stack.yml` 根级）：
  - `deploy.placement.constraints` — 钉节点（如 `node.labels.tier == primary`；ubuntu→primary / ubuntu-home→secondary / orbstack→edge）
  - `deploy.replicas` / `deploy.mode` — 副本数与模式
  - `deploy.restart_policy` — 重启策略（condition、delay、max_attempts、window）
  - `deploy.resources.limits/reservations` — 内存/CPU 限制
  - `networks` — 仅 `overlay` 网络，`host`/`macvlan` 等需特殊场景单独评估
- **禁止字段**：`build`、`network_mode: host/bridge`（除白名单）、`tmpfs`、`devices`、`privileged`、`security_opt`（stack deploy 忽略，FUSE/挂载类服务留 systemd/compose）

## 默认凭证
- 支持配置用户密码的服务，默认用户名: `admin`
- 默认密码: 不入库（2026-10-08 起仓库公开）；真实值记录在本机 `.codem/memory/local.md`，注入走各服务 `stack.override.yml`
- 通过环境变量注入（如 `GOTIFY_DEFAULTUSER_NAME`, `GOTIFY_DEFAULTUSER_PASS`）

## 示例模板（Swarm stack.yml）
```yaml
version: "3.8"
services:
  service-name:
    image: image:tag
    container_name: container-name
    environment:
      - ENV_KEY=value
      - SECRET_KEY=${SECRET_KEY}  # 敏感值留空，由 stack.override.yml 注入
    volumes:
      - ./data:/app/data
    ports:
      - "port:port"
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "healthcheck-command"]
      interval: 30s
      timeout: 10s
      retries: 3
    deploy:
      placement:
        constraints:
          - node.labels.tier == primary
      replicas: 1
      restart_policy:
        condition: on-failure
        delay: 5s
        max_attempts: 3
        window: 120s
      resources:
        limits:
          memory: 1G
        reservations:
          memory: 512M
networks:
  default:
    driver: overlay
    attachable: true
```

---

### 白名单例外（唯一允许保留 compose/systemd 的服务，**不受上述 swarm-only 约束**）
1. **`juicefs/`** — 仅 `docker-compose.mac.yml`（Mac 侧挂载/failover）；元数据 redis 2026-10-13 已从 compose 迁入 swarm 栈 `juicefs_jfs-redis`（AOF 数据本地盘 `/docker-data/juicefs/redis`；swarm ingress 只能 0.0.0.0:6390，LAN 暴露扩大且无鉴权属已知取舍）；**FUSE 挂载本身在 systemd，swarm 无法承载**（stack deploy 忽略 privileged/devices/security_opt，apparmor 挡 mount，论证见 `nodes/swarm.md`）
2. **`openlist/` `rustfs/` `tailscale/`** — Mac 本地基建（本地镜像/宿主网络/TUN，swarm 约束不适用）
3. **`orca/` `rustfs/` `tailscale/`** — 仍无 `stack.yml` 的存量 compose 例外（FUSE / TUN / 宿主网络，swarm 无法承载）；**P3 = 钉 ubuntu（primary）运行**。`lobehub/` `ngrok/` `openhands/` `paseo/` `shared/nginx/` 已补 `stack.yml` 走 swarm 部署，其原 compose 副本 2026-11-05 已归档到工作区外（不再是例外）

> `nodes/deploy-compose.sh` 仅为上述例外服务保留（原 `deploy.sh` 已重命名，明确仅用于 compose 白名单及无 stack.yml 遗留服务）。

---

# Cloudflare Tunnel 公网服务映射

## 公网域名
- 域名: `r9zbjcb.dpdns.org`
- Tunnel ID: `100f2fe4-e872-474d-b916-e4d0086ffe2b`
- Account ID: `ea976906fe53a97d375627d5a0bb0402`

## 双隧道架构（2026-10-13 合并单目录 `cloudflared/`，compose 全退役）
| 隧道 | 服务名 | 副本/约束 | 路由真相源 | 管理方式 |
|------|--------|-----------|------------|----------|
| **主 tunnel** | `cloudflared` | 2 副本钉 ubuntu | `cloudflared/config.yml` | Swarm 栈 `cloudflared_cloudflared` |
| **Edge tunnel** | `cloudflared-edge` | 每节点 1 副本 | `cloudflared/routing.yml` | Swarm 栈同名，`edge.sh` 管理 init/sync/route/info |

> **栈名**：`cloudflared`（单栈双服务）。部署命令 `nodes/stack.sh cloudflared deploy ubuntu` 同时下发两服务。

## 主 Tunnel 变更流程（零停机滚动，Mac 域名入口）
**禁止直接 restart/stop**。
1. 编辑 `cloudflared/config.yml`（真相源）
2. 同步到 ubuntu **和 ubuntu-home** 两节点的 `/docker-data/cloudflared/config.yml`（2 副本分钉两节点，**只同步一台必致两副本 ingress 不一致——2026-10-20 实踩：只同步 ubuntu-1，paperclip 公网 404（home 副本旧 config 无该 hostname）**）
3. `docker --context ubuntu-1 service update --force cloudflared_cloudflared && docker --context ubuntu-home service update --force cloudflared_cloudflared`（或 `nodes/stack.sh cloudflared deploy ubuntu` + ubuntu-home 重部署）

### 添加新服务（主 tunnel）
1. 编辑 `cloudflared/config.yml` 添加 ingress 规则（origin 写 `http://host.docker.internal:PORT`——ubuntu 侧即本地 mesh 端口）
2. 添加 DNS 路由（cf CLI 或 cloudflared tunnel route dns）
3. 同步 config 并滚动重部署（见上）

## Edge Tunnel 变更流程（远端节点直连，不绕 Mac）
- 声明源：`cloudflared/routing.yml`（每节点一段 marker，改完必须 `cloudflared/edge.sh <node> sync` 渲染下发）
- 工具：`cloudflared/edge.sh <node> init|sync|route <域名>|info`（init/route/info 需 `cloudflared/cert.pem`，见 CERT-README.md）
- 节点路径：`/docker-data/cloudflared/` 下 `config-edge.yml`（渲染产物勿手改）+ `credentials-edge.json`（凭证本地盘例外，不上 jfs-ol）
- 部署：`nodes/stack.sh cloudflared deploy <node>`（init 自动执行）；sync 改 config 后 `docker --context <node> service update --force cloudflared_cloudflared-edge` 滚动重建——config 只读挂载，restart 不重读
- 新节点接入：`nodes/nodes.sh` 登记 → `edge.sh <node> init` → routing.yml 填 ingress → `sync` → `route <域名>` → curl 验证

## 端口分配规则
- 端口 1-65535，**公网 Web 服务用 8300-8399**
- 内网/Tailscale 仅服务（如 openlist ubuntu 实例 5244/5246）不受上述范围限制
- 已用端口查各服务 `stack.yml` 的 `ports:` 字段
- 新增端口前用 `docker ps --format '{{.Ports}}'` 确认无冲突

## Cloudflared 配置文件路径
- 仓库真相源：`/Users/liu/Code/docker-service/cloudflared/config.yml`（主）、`cloudflared/routing.yml`（edge）
- ubuntu 节点运行时：`/docker-data/cloudflared/config.yml`（主）、`/docker-data/cloudflared/config-edge.yml` + `credentials-edge.json`（edge）
- 凭证/证书：`cloudflared/credentials.json`、`cloudflared/cert.pem`、`cloudflared/credentials-edge.json`（均 gitignored，不入库）

## Cloudflare CLI 政策（2026-10-23，用户拍板）
- **cf CLI 唯一工具，wrangler 已卸载（含 `bunx wrangler`）**；用法/踩坑详见 `~/.cloudflare/CF_CLI_POLICY.md`
- 部署 Workers：`cf deploy`（Build Output Specification）；D1：`cf d1 query <db-id> --sql`；遥测：`cf o11y telemetry query`


## Swarm 镜像来源与拉取（强制）
- **禁止自建镜像（2026-10-24 用户定规）**：不得 `docker build`/`buildx`、不得写 Dockerfile 叠加层、不得产出 `:local` 自建 tag。一律用上游**官方镜像**，功能差异只能通过**配置**解决（环境变量、command/entrypoint 参数、bind 挂载配置文件、sidecar 官方镜像组合）。官方镜像做不到的，先停下来报给用户，不得自行 build 绕过
- **只认上游官方镜像（2026-11-05 用户定规）**：`官方` = 上游项目/组织自己发布的镜像（Docker Hub 官方组织、项目 GHCR，以及 `ghcr.nju.edu.cn` 这类镜像加速前缀所代理的原上游镜像）。**第三方/社区重打包一律不用**：`harveyff/cumora-server`、`edoburu/pgbouncer`、`pgbouncer/pgbouncer`（Canary9 维护，非 pgbouncer 项目）、`hiyouga/penguinharness`（对应另一同名项目 Prism-Shadow，非本仓服务上游）等均属此类。即便只剩第三方镜像可用，也保持现状并报用户，不得拿第三方镜像凑数
- 存量 `:local` / 裸短名（cumora、memos-plugin、nanomuse relay、omnigent-pgbouncer、opendots、openmuse、penguin-harness、vicoa、dario、youtu-agent，及 `orca` 的 `build:`）属历史遗留：2026-11-05 联网核实**无官方公开在线镜像**，只能保持现状或经用户决策后迁到官方镜像，不得新增、不得重建；已迁到在线镜像的见 AGENTS.md 黑名单注记
- **哪里跑任务，就在哪里 `docker pull`**（ubuntu / ubuntu-home / orbstack 各自拉）
- **禁止**在 Mac/OrbStack 拉完再 `docker save | ssh … docker load` 中转到其它节点
- `nodes/stack.sh deploy` 会在目标节点自动 pull 公共镜像
- 拉取失败应修该节点网络/镜像源，不得改走 Mac 中转


# Docker 镜像加速

## Registry Mirrors 配置
配置文件: `~/.docker/daemon.json`
```json
{
  "registry-mirrors": [
    "https://docker.1ms.run",
    "https://dockerpull.org",
    "https://docker.rainbond.cc",
    "https://ghcr.nju.edu.cn"
  ]
}
```

## ghcr.io 镜像加速
ghcr.io (GitHub Container Registry) 镜像可通过以下镜像源加速（按优先级排序）:

| 优先级 | 加速商 | 加速地址 | 优势 | 限制 |
|--------|--------|----------|------|------|
| 1 (首选) | 毫秒镜像 | `ghcr.1ms.run/owner/image:tag` | 专属 GHCR 加速，延迟极低，懒加载缓存，镜像 HASH 同源 | 公开免费，无额度限制 |
| 2 | 南京大学 | `ghcr.nju.edu.cn/owner/image:tag` | 高校公益源，稳定性极强，企业生产可用 | 仅加速 ghcr 仓库 |
| 3 | DaoCloud | `ghcr.m.daocloud.io/owner/image:tag` | 全能仓库，兼容 ghcr/dockerhub/gcr | 大镜像偶有缓存延迟 |

拉取策略: 优先用 `ghcr.1ms.run`，失败或超时回退南京大学，再回退 DaoCloud。

使用方法:
```bash
# 拉取镜像（首选）
docker pull ghcr.1ms.run/block/buzz:main

# 重新打标签为标准 ghcr.io 引用
docker tag ghcr.1ms.run/block/buzz:main ghcr.io/block/buzz:main
```

---


# Uptime Kuma 已于 2026-10-08 删除（空库故障不恢复，数据归档 `juicefs-fs:/archive/uptime-kuma/`），监控一致性规则随之废止
---

# OrbStack Docker 环境

## 概述
项目使用 OrbStack 替代 Docker Desktop 来管理 Docker 容器。OrbStack 兼容 docker 和 docker-compose 命令。

## Docker Context 切换
确保使用正确的 docker context:
```bash
# 查看可用 contexts
docker context ls

# 切换到 OrbStack
docker context use orbstack

# 验证当前 context
docker context show
```

## 常见问题
如果遇到 `unix:///Users/liu/.docker/run/docker.sock` 连接错误，说明 docker context 设置为 Docker Desktop 而非 OrbStack，需要执行 `docker context use orbstack` 切换。

## OrbStack vs Docker Desktop
- OrbStack 更轻量、启动更快
- 完全兼容 Docker CLI 和 Docker Compose
- 支持 Linux 环境运行 (orb run 命令)
- docker socket 路径: `unix:///var/run/docker.sock` (OrbStack) vs `unix:///Users/liu/.docker/run/docker.sock` (Docker Desktop)
