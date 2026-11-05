# Swarm 切换执行剧本（Phase 2 维护窗口）

> 前提：Phase 0/1 已完成（stack 文件 35 个已验证、svcnet overlay 已建、jfs-ol 双节点可挂、Mac standby 基建 up）。
> 本剧本是停机窗口的逐步执行清单；每步有验证点，失败按「回滚」节处理。

## 0. 前置检查（窗口开始前）

```bash
# ubuntu-1（manager）
systemctl is-active juicefs-ol-mount          # FUSE 必须 active
docker node ls                                # ubuntu Ready/Manager，orbstack Ready/Worker
# Mac（worker）
docker --context orbstack ps --filter name=jfs-ol-mount-mac   # healthy
docker network ls --filter name=svcnet                       # 两节点均可见（swarm 全局网络）
# 镜像就绪：ubuntu 上 12 个本地构建 tag（build-amd64-all.sh 产物）+ memos-plugin:local-amd64
ssh ubuntu 'docker images --format "{{.Repository}}:{{.Tag}}" | grep -E "local|codem"'
```

⚠️ 已知坑：Mac VM `/docker-data/jfs-ol` 是 FUSE 挂载点，**挂载前 VM 本地目录中可能残留旧数据**（bifrost/llm-mux/dario/9router/youtu 等服务在 jfs-ol-mount-mac 部署前以该路径为 bind 源写入的数据），已被 FUSE 遮盖。停机后按 §3 抢救。

✅ 已完成（2026-10-10）：Mac VM 本地盘凭证路径已布放（P0 漂移演练前置）——`/docker-data/cloudflared/{config.yml,credentials.json}`、`/docker-data/ai-gateway/config.yml`、`/docker-data/tencentdb-agent-memory/{tdai-gateway,memory-proxy}.yaml`，经 `docker run --rm -v /:/host -v $PWD:/src:ro alpine cp` 写入（OrbStack VM 路径标准方法，见 F032）。

⚠️ 硬规则：**ubuntu 禁落编排 yml**（真相源只在仓库）。swarm 部署经 `stack.sh` 的 `docker --context` 客户端解析，不落盘 ✓；但**rsync 构建源码到 /docker-data/build/ 时必须排除** `--exclude docker-compose*.yml --exclude stack.yml`（2026-10-10 曾误传 18 个 yml 含 2 个凭证 override，已清理；重跑构建前先检查）。

## 1. 停机（顺序：消费者 → 存储）

```bash
# 1) Mac 全部业务容器（保留 cloudflared-a/b 到最后，保留 jfs-ol-mount-mac/jfs-redis-replica/openlist-standby 基建）
cd /Users/liu/Code/docker-service
docker ps --format '{{.Names}}' | grep -vE 'cloudflared-|jfs-ol-mount-mac|jfs-redis-replica|openlist-standby' > /tmp/stop-list
# 逐个 down（compose 项目）或 docker stop；确认无业务容器在写盘
# 2) cloudflared-a/b（最后停，入口断）
cloudflared/reload.sh 与 docker-compose.mac.yml 均于 2026-10-13 删除（swarm-only）——当时操作等价于停 Mac 侧两副本，回滚用 git history 取回
# 3) ubuntu-1：openclaw/hermes/octop/memos（deploy.sh 起）
ssh ubuntu 'for s in openclaw hermes octop memos; do docker stop $(docker ps -q --filter name=$s); done'
# 保留：cloudflared-edge 容器（ubuntu 公网入口，部署文件 cloudflared/docker-compose.yml，域名 502 可接受窗口内）、juicefs-ubuntu 栈、openlist u1、1Panel 栈（勿动）
```

## 2. Mac VM 遮盖数据抢救

```bash
# jfs-ol-mount-mac 卸载后露出 VM 本地旧目录（OrbStack VM 路径）
docker compose -f juicefs-mac/docker-compose.yml stop jfs-ol-mount-mac
docker run --rm -v /:/host alpine ls -la /host/docker-data/jfs-ol/   # 看底层残留
# 若有数据 → rsync 到 jfs-ol（经 ubuntu 或重新挂载后）；若空 → 直接跳过
docker compose -f juicefs-mac/docker-compose.yml start jfs-ol-mount-mac
```

## 3. 数据迁移（Mac → jfs-ol / 节点本地盘）

rsync 模板：`sshpass -e rsync -a --exclude log/ <SRC>/ zhangliu@100.113.73.61:<DST>/`（SSHPASS 由 gitignored 凭证层提供，不写进命令）

### 上 jfs-ol（文件/数据库卷，目标 /docker-data/jfs-ol/<service>/）
| 服务 | 源（Mac） | 目标 |
|---|---|---|
| omniroute | ⚠️ named volume 在 OrbStack VM 内不可直接 rsync，先拷出：`docker run --rm -v omniroute-data:/src -v ~/Code/docker-service/data-tmp/omniroute:/dst alpine cp -a /src/. /dst/` → 再 rsync data-tmp/omniroute/ | jfs-ol/omniroute/data/ |
| omniroute-redis | `omniroute/data/redis/` | jfs-ol/omniroute/redis/ |
| ai-gateway | `ai-gateway/data/` | jfs-ol/ai-gateway/data/ |
| openviking | `openviking/data/` | jfs-ol/openviking/data/ |
| tencentdb 3件套 | `tencentdb-agent-memory/data/{memory-core,memory-hub,memory-proxy}/`（tdai-memory 为旧遗留不迁） | jfs-ol/tencentdb-agent-memory/ 同名 |
| memos-plugin | `memos-plugin/data/` | jfs-ol/memos-plugin/data/ |
| deepseek-harness | `deepseek-harness/data/` | jfs-ol/deepseek-harness/data/ |
| multica | `multica/data/postgres/` → postgres/；`multica/data/uploads/` → uploads/ | jfs-ol/multica/ |
| nanomuse | `nanomuse/data/cloud/` → cloud/；`data/app/` → app/；`nanomuse/workspace/` → workspace/ | jfs-ol/nanomuse/ |
| openmuse | `openmuse/data/{api,browser-profiles}/` | jfs-ol/openmuse/ |
| opendots | `opendots/data/app/` | jfs-ol/opendots/app/ |
| omnigent | `omnigent/data/{postgres,artifacts}/` | jfs-ol/omnigent/ |
| cumora | `cumora/postgres-data/` → postgres/；`cumora/data/redis/` → redis/ | jfs-ol/cumora/ |
| litellm | `litellm/postgres-data/` | jfs-ol/litellm/postgres/ |
| gotify | `gotify/data/` | jfs-ol/gotify/data/ |
| penguin-harness | `penguin-harness/data/` | jfs-ol/penguin-harness/data/ |
| 9router | `9router/data/` → data/；`9router/data/codem-home/` → codem-home/ | jfs-ol/9router-home/ |
| open-connector | `open-connector/data/` | jfs-ol/open-connector/data/ |
| dpanel/dockge | `dpanel/data/`、`dockge/data/` | jfs-ol/dpanel|dockge/data/ |
| hermes(zfs→jfs-ol) | ubuntu: `/docker-data/zfs/hermes/data/` | ubuntu: jfs-ol/hermes/data/（本机 cp） |
| bitwarden/archive | 预迁移完成（rsync 14185，见 /docker-data/jfs-ol/） | — |

### 节点本地盘（凭证/热写例外，目标 /docker-data/<service>/）
| 文件 | 源（Mac） | 目标（ubuntu） |
|---|---|---|
| ai-gateway config | `ai-gateway/config.yml` | /docker-data/ai-gateway/ |
| tencentdb yamls | `tencentdb-agent-memory/config/{tdai-gateway,memory-proxy}.yaml` | /docker-data/tencentdb-agent-memory/ |
| nanomuse config | `nanomuse/config/config.toml` | /docker-data/nanomuse/config.toml |
| litellm config | `litellm/config.yaml` | /docker-data/litellm/ |
| cliproxyapi 全套 | `cliproxyapi/{config.yaml,auths/}` | /docker-data/cliproxyapi/ |
| proxy 套件 | `proxy/{config.json,data/mihomo/,clash.yaml,nginx.conf}` | /docker-data/proxy/ |
| shared-nginx | `shared/nginx/{nginx.conf,htpasswd-paseo}` | /docker-data/shared/ |
| cloudflared | `cloudflared/{config.yml,credentials.json}` | /docker-data/cloudflared/（两节点各一份；Mac 侧用 VM 路径同路径） |
| openclaw 本地盘 | ubuntu 已在 /docker-data/openclaw/ | — |
| openbot/cliproxyapi 同理 | ubuntu 已就位 | — |

## 4. Stack 部署（顺序：P0 → 验证 → 非 P0）

```bash
cd /Users/liu/Code/docker-service
# P0（默认钉 ubuntu；cloudflared 自带 spread 双副本）
for s in cloudflared omniroute ai-gateway openviking tencentdb-agent-memory memos-plugin; do
  bash nodes/stack.sh $s deploy ubuntu || break; sleep 8
done
# 验证 P0 后非 P0（全部）
for s in openclaw hermes octop memos deepseek-harness multica nanomuse tailcat gotify penguin-harness \
         9router dario cliproxyapi headroom open-connector omnigent cumora proxy dpanel dockge \
         openmuse opendots openbot youtu-agent bifrost llm-mux litellm; do
  bash nodes/stack.sh $s deploy ubuntu
done
bash nodes/stack.sh shared/nginx deploy ubuntu   # 目录名含斜杠，单独跑
```

## 5. 验证清单

```bash
# mesh 端口抽查（Mac 宿主即 worker，也应监听）
for p in 4001 20128 1933 8420 18799 8305 8399 8314; do curl -s -o /dev/null -w "$p:%{http_code} " http://127.0.0.1:$p/; done; echo
# 公网域名抽查（走 CF）
for d in ai omniroute openviking memory-hub memos-plugin bitwarden cumora nanomuse dsh multica; do
  curl -s -o /dev/null -w "$d:%{http_code}\n" https://$d.r9zbjcb.dpdns.org/
done
# ubuntu-edge 域名（openclaw/hermes/octop，cloudflared-edge 保持未动）
docker --context ubuntu-1 stack ps cloudflared   # 2/2 running，spread 两节点
docker --context ubuntu-1 stack ls              # 全部 stack 就绪
# 服务间链路：hermes 记忆网关、nanomuse→ai-gateway、cumora→postgres
```

## 6. 回滚（任一关键验证不过）

```bash
# 1) 删 stack：bash nodes/stack.sh <svc> rm（或 docker --context ubuntu-1 stack rm <svc>）
# 2) 数据回滚：jfs-ol 为源新增写入，原 Mac 目录未删 → 直接 Mac compose up
# 3) cloudflared：compose 已删（2026-10-13），双副本回 Mac compose 需先从 git history 恢复 docker-compose.mac.yml
# 4) 入口不变（config.yml/routing.yml 未改），Mac 起服务即恢复
```

## 7. 窗口后（t-a3522686，另行执行）

Mac 旧 compose 目录归档（数据目录不删，观察 1 周后清理）、AGENTS.md/local.md 更新运行位置、P0 漂移演练（t-51a03e03：drain ubuntu → orbstack 8 服务漂移）。
