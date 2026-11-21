# Docker Swarm 集群（2026-10-10 启用）

> 2026-10-09 曾否决 Swarm（无 3 manager 撑不起 Raft 多数派），2026-10-10 用户改判：双节点起步、Mac mini 兜底、后续新节点直接 join。~~单 manager 无 HA 属已知取舍~~ **2026-10-13 已补 3 manager**（ubuntu + ubuntu-home + orbstack 全 promote），容忍 1 台 manager 故障，quorum 问题闭环。

## 拓扑

| 节点 | 角色 | 引擎 | 说明 |
|---|---|---|---|
| ubuntu-1（100.113.73.61，Tailscale） | **manager（Leader）** | 29.5.2 | swarm 控制面在主力算力节点；默认承载全部服务 |
| ubuntu-home（100.115.222.17，Tailscale） | **manager** | 29.5.2 | **P0 后备节点**（2026-10-12 用户定案，漂移优先级第二）；⚠️ 仍 0 任务——管理链路 2026-10-13 已打通（key 已布、`docker context ubuntu-home` 可用、stack.sh 白名单+FUSE 守卫就绪），但从未漂移演练，首次上任务前须在该节点验证 docker pull（stack.sh deploy 会自动在目标节点 pull；禁止 Mac save|load 中转） |
| orbstack（Mac mini） | **manager** | 29.4.0（OrbStack）；label `tier=edge` | 兜底位（漂移优先级最低，仅保 P0）；2026-10-13 promote 凑 3 manager 多数派 |

- 节点 label：`tier=primary|secondary|edge`（ubuntu / ubuntu-home / orbstack）；`nodes/stack.sh` 按部署目标注入 `node.labels.tier == …`，不再用 `node.hostname`
- advertise-addr 走 Tailscale IP（跨机数据面/控制面均经 Tailscale）
- overlay 地址池：`10.200.0.0/16`（size 24）——避开 ubuntu LAN `10.111.102.0/24` 与 1Panel 存量 `172.x` 网段
- `docker_gwbridge`：ubuntu-1 **手工预建** `172.20.0.0/16`（swarm 自动建的默认 `172.18.0.0/16` 与 1Panel skillhub 网段冲突）；OrbStack 自选 192.168.x 无冲突
- join token 不入库（仓库公开）；manager 上 `docker swarm join-token worker` 现取
- docker context：Mac 侧 `ubuntu-1`（ssh://zhangliu@…）、`ubuntu-home`（ssh://liu@…，2026-10-13 key 已布、实测可用）、`orbstack`（本机 VM）；⚠️ 含 `@` 的凭证经 agent 命令行传递会被 harness 改写，远程执行一律 base64（见 本地.md ubuntu-home 节）

## 新节点接入 checklist

1. `nodes/nodes.sh` 登记 + docker context + `cloudflared/edge.sh <node> init`（公网入口）
2. Docker 29.x：**live-restore 默认开启且与 swarm 互斥**——写 `/etc/docker/daemon.json`：`{"live-restore": false}`，然后重启 dockerd（重启会停掉本机全部容器，见下方坑）
3. 内核模块（Ubuntu 22.04 裸机默认不全；缺失时 iptables-nft 报误导性 `unknown option` 错误，见坑）：
   ```bash
   modprobe vxlan ip_vs ip_vs_rr ip_vs_wrr ip_vs_sh xt_mark xt_ipvs xt_REDIRECT
   ```
   持久化到 `/etc/modules-load.d/docker-swarm.conf`（ubuntu-1 已建）
4. 查 `docker network inspect` 现有网段：若 `172.18.0.0/16` 已被占，在首个 overlay 服务部署**前**手工预建 gwbridge（换空闲段）：
   ```bash
   docker network create --subnet 172.20.0.0/16 \
     --opt com.docker.network.bridge.name=docker_gwbridge \
     --opt com.docker.network.bridge.enable_icc=false docker_gwbridge
   ```
5. join：manager 上 `docker swarm join-token worker` 取命令，在节点执行，`docker node ls` 验证

## 已验证能力（2026-10-10 实测）

- overlay 网络跨节点 DNS 解析 + ping：ubuntu↔Mac 0% 丢包、~0.2ms（同 LAN P2P 直连）
- 路由网格（published ports）：任务跑在 ubuntu 时，**两节点**各自 `127.0.0.1:<port>` 均返回 200（Mac 的流量经 mesh 跨 Tailscale 转发到 ubuntu）
- `docker swarm init` 不触碰存量容器/网络（1Panel 栈无感）

## 坑（实踩）

- **Docker 29 默认 live-restore=true**，与 swarm 互斥；关闭后每次 dockerd 重启/升级会停掉全部非 swarm 容器，且 `unless-stopped` 策略**不会自动拉起**（Docker 29 行为），必须手动批量恢复：
  ```bash
  docker ps -a --format '{{.ID}} {{.Status}}' | grep Exited | \
    grep -vE 'days|weeks|months' | awk '{print $1}' | xargs -r docker start
  ```
  （2026-10-10 ubuntu-1 实事故：重启后 ~75 容器全停，手动拉回）
- iptables-nft 报 `unknown option "--to-port"/"--set-mark"`、`Couldn't load match 'ipvs'` = 对应**内核模块未加载**（xt_REDIRECT/xt_mark/xt_ipvs），不是 iptables 坏了；swarm 服务"Running 但端口 connection refused"多半是这个，修完 `docker service update --force <svc>` 重编程
- swarm 任务拉镜像可能不走 daemon mirror 配置直连 registry（被墙）——优先本地已有镜像，或先手动 `docker pull`
- OrbStack 官方资料对 swarm 支持语焉不详/说不行，实测 join/overlay/路由网格全可用（Mac worker 已在线）
- **Mac(OrbStack) 路由网格跨节点转发在 drain/uncordon 大规模重调度后失效**（2026-10-10 P0 漂移演练实踩）：Mac `127.0.0.1:<mesh port>` TCP 握手成功但 HTTP 数据超时（0 bytes）；ubuntu 侧端口全通。Phase 0 曾验证可用，churn 后失效，根因未深挖（疑 ingress sandbox IPVS 回程/vxlan 大包）。**workaround：Mac 经 Tailscale 直达 `100.113.73.61:<port>`（mesh 绑 0.0.0.0，实测 200）**。影响：P0 真实故障漂 Mac 后，Mac 本机入口（host.docker.internal）不可用，需走 ubuntu IP 或修 mesh
- **FUSE 挂载无法进 swarm（2026-10-13 实锤，juicefs swarm 化尝试）**：stack deploy 启动即忽略 `privileged` / `devices` / `security_opt`（警告 "Ignoring unsupported options"；`cap_add` 支持）；`docker service create` CLI 无 `--security-opt`/`--device`。而 FUSE 的 mount 系统调用被 docker-default apparmor profile 挡（go-fuse 回落 fusermount，镜像里通常没有），唯一解法 `apparmor=unconfined` 只有 `docker run` 能设。**结论：FUSE/宿主级挂载继续 systemd，别尝试 swarm 化**。docker run 实测可用组合：`--cap-add SYS_ADMIN --device /dev/fuse --security-opt apparmor=unconfined`（+ bind rshared 可传播回宿主）。附带沉淀：`juicefs/rebuild-dependents.sh` 看门狗（Mac cron）在挂载重挂后自动重建依赖容器，ENOTCONN 故障模式闭环
- 漂移演练回踩坑（2026-10-10）：① ghcr.io 镜像 swarm agent resolve 验证被墙挂起（任务卡 Preparing 无报错）→ 两节点 retag 无 registry 前缀的 local tag 绕过；② healthcheck 无/短 `start_period` 在 FUSE 冷数据上会被杀循环（openviking 60s→5m、multica postgres →2m，已写入 stack.yml）；③ drain 强停 + FUSE 写中断 → postgres WAL 损坏（`pg_resetwal -D <data> -f`，须 `--user 999:999`）；④ 演练期间漂移节点写入的 stale pid 文件（memos-plugin bridge.pid）回漂后误 kill 容器内进程致死；⑤ cloudflared 凭证权限 600 时容器非 root 读不了（须 644）；⑥ stack deploy 滚动失败后服务卡 `update paused`，新任务被立即 SIGTERM（143），`service update --force` 解除
- **Mac compose cloudflared-a/b 已退役**（2026-10-10 用户批准）：swarm cloudflared 2/2（钉 ubuntu）是唯一 tunnel 连接器；退役背景即上条 Mac mesh 失效（旧栈 origin 走 host.docker.internal 轮询到坏 origin 致域名全 000）。回滚：compose 文件 2026-10-13 已删（swarm-only 收敛），需要时从 git history 取 `cloudflared/docker-compose.mac.yml` 重建（需 Mac mesh 已修复或 origin 可达）
- **openviking 钉 Mac mini（2026-10-24，用户指定）**：`openviking/stack.yml` 约束 `node.hostname == orbstack`，镜像固定 `openviking:v0.5.2`（本地 tag，见 stack.yml 注释；不要用 `ghcr.io/...:latest`：Mac swarm agent resolve 被墙，任务卡 Preparing）。依赖：Mac 必须 `Active`（原为 Drain，`docker node update --availability active orbstack`）且 `jfs-ol-mount-mac` 在跑。已知三个坑：
  - **SQLite 不能放 FUSE**：`usage_audit.sqlite3`（WAL）在 jfs-ol 上启动即 `disk I/O error`，与 `queue` 同样挂本地盘 `/docker-data/openviking/usage_audit`（uid 1001）；向量库 `vectordb/context/store`（RocksDB）读到缺失对象同样 I/O 错误，坏后整目录移走让它按 `viking/` 正文重建。
  - **S3 侧对象会缺失**：2026-10-24 扫描 `openviking/data` 7070 个文件有 176 个读不出（`NoSuchKey`，阿里云盘上无该 chunk，含 `users.json`）。ubuntu 靠 writeback 本地缓存命中看不出来，Mac 无缓存一读就炸。排查：`find ... -print0 | xargs -0 -P32 sh -c "timeout 25 head -c1 \"$0\""` 找读不出的文件；修复：从旧副本（Mac `openviking/data` 10-11 副本）`rm` 后重写回，等 `rawstaging` 清空再让 Mac 读。**其它 jfs-ol 目录未扫，同类风险存在**。
  - **Mac 读回源慢**：OpenList→阿里云盘首字节实测 30–60s，`juicefs mount` 默认 `--get-timeout 60s` 会失败；`docker-compose.mac.yml` 已加 `--get-timeout 300 --io-retries 3 --cache-size 5000`，openviking 的 `start_period` 放宽到 15m。
- **公网 cloudflared 的 openviking origin 不能写 `host.docker.internal:1933`（2026-10-24）**：ubuntu 宿主上 `ov-ua-proxy.service`（用户级 systemd）占 `127.0.0.1:1933` 并转发回公网域名；openviking 不在 ubuntu 时 cloudflared 命中该代理 → 请求成环、公网超时。改直连 Mac TS 地址 `http://100.123.159.113:1933`（`cloudflared/config.yml`，ubuntu + ubuntu-home 节点本地盘两份须同步）。openviking 迁回 ubuntu 时需改回。
- **overlay MTU 1450 > tailscale0 MTU 1280（2026-10-24 记录，暂不处理）**：VXLAN 封装后外层 1500，过 tailscale 时被内核分片。实测影响可忽略：ubuntu 16 天 `IpFragCreates 54`，同期 tailscale0 约 4.3 亿包；服务和依赖大多钉在同一节点，跨节点大包少。修复要删掉 `svcnet`/`ingress` 再加 `--opt com.docker.network.driver.mtu=1230` 重建，全部服务要重新部署，会中断。出现以下任一情况再做：跨节点调用小请求正常但大响应卡住；服务拆到不同节点；或因别的原因重建 swarm 时顺手改。

## 配置加固基线（2026-10-11，全部栈生效）

Swarm 化时的配置缺口已全量补齐，**新写/改栈文件必须保持以下基线**：

| 项 | 基线 | 原因 |
|---|---|---|
| `restart_policy.condition` | `on-failure` | swarm 默认 `any` + `max_attempts:0` 会把退出码 0 的一次性任务无限重启 |
| `update_config` | `parallelism: 1` + `delay: 10s` | 默认 `delay: 0` + `order: stop-first` → 单副本服务更新必硬停机；失败默认 `pause` 会卡死需 `--force` 解救 |
| `logging` | `json-file` + `max-size: 5m` + `max-file: 10` | 默认 json-file 不轮转，会填满 `/var/lib/docker` |
| `stop_grace_period` | 数据库 30s / redis 15s / 有状态本地盘 20s | 默认 10s，慢盘（jfs-ol）上 pg 来不及干净关闭 → WAL 风险 |
| `healthcheck` | 必须有；`start_period` 不能省 | 太短/缺失在 FUSE 冷数据上会被杀循环（buzz_relay、openviking 实踩） |

- **探针必须在容器内实测**（镜像常有 curl/wget/node/python 缺项）：`docker --context ubuntu-1 exec <c> <tool> ...`。
  已验证可用的探针矩阵见各 stack.yml；trailing 惯例：HTTP 服务优先 `/health`，其次 `/`，redis 用 `redis-cli ping`。
- 未部署的栈（bifrost/cliproxyapi/dario/llm-mux/memos/proxy/youtu-agent/shared-nginx）暂未加 healthcheck，
  **部署前必须实测补上**；`tailcat` 镜像无 `sh`（无法 exec 探针），保持无 healthcheck。
- `buzz_minio-init` 是一次性任务，保留 `restart_policy.condition: none`（它失败后不重试，
  bucket 缺失需人工确认）。
- 2026-10-24 基线复查（在跑的 21 个服务）：补 healthcheck——`lobehub_searxng` 用 wget `/healthz`，`openlist_openlist` 用 busybox wget `/ping`（以前以为镜像没有 wget，是误判）；补 `stop_grace_period`——lobehub postgres 30s、redis 15s、openlist 20s；内存上限：searxng 64M→512M，`buzz_minio` 256M→512M（原来占用 84%）；`buzz_redis` 的密码从 stack.yml 移到 override，通过 `$$REDIS_PASSWORD` 运行时注入。
- 凭证也不能写进 `command`/`healthcheck`：这两处同样会进入 stack.yml 入库。写法参考 `buzz/stack.yml` 的 redis：`sh -c 'exec ... "$$VAR"'`，healthcheck 用 `REDISCLI_AUTH="$$VAR"`。

## jfs-ol FUSE 守卫（`nodes/stack.sh`，2026-10-11）

`stack.sh deploy` 渲染后若发现栈 bind 了 `/docker-data/jfs-ol`，会先校验目标节点 FUSE 是否 active
（ubuntu: `systemctl is-active juicefs-ol-mount`；orbstack: `jfs-ol-mount-mac` 容器在跑），
未就绪即中止部署。FUSE 未挂时 bind 源是空本地目录，容器会静默写本地盘、与网盘分叉，故做** fail-closed **。

## 部署后验收清单

```bash
docker --context ubuntu-1 service ls                      # REPLICAS 无 0/N
docker --context ubuntu-1 service ps <svc>                # 无 Failed/Rejected
# 公网域名抽查（cloudflared/config.yml 内 active hostname）
```

## 部署模型（2026-10-10 全量落地；2026-10-13 三节点定案）

- 全部在跑服务已 swarm 化：各服务 `<service>/stack.yml`（默认由 stack.sh 注入 `node.labels.tier == primary`），`nodes/stack.sh <svc> deploy [ubuntu|ubuntu-home|orbstack]` 部署（已带 `--resolve-image=never`）
- 镜像策略：公共镜像在**运行任务的节点**上 `docker pull`（或该节点能直连 registry）；**禁止**经 Mac/OrbStack `docker save|load` 向 Swarm 节点灌镜像
- 服务放置与漂移优先级（2026-10-12 用户定案）：**ubuntu-1（主）→ ubuntu-home（P0 后备，范围 P0 无状态、数据 SSD `/run/media/liu/SSD/CloudStorage/Virtual/Docker`）→ Mac orbstack（最后兜底，仅保 P0 镜像）**
- quorum：3 manager（ubuntu / ubuntu-home / orbstack，2026-10-24 TS 重建后重新 promote），容忍 1 台 manager 故障
- 公网入口：Mac 域名统一走 swarm `cloudflared` 栈（2 副本钉 ubuntu，origin `host.docker.internal` = ubuntu 本地 mesh）；远端节点独立域名走 `cloudflared/` 的 edge tunnel（`edge.sh` 管理，2026-10-13 与原 cloudflared-edge/ 合并）
- ⚠️ ubuntu-home 部署前置：SSH key 生效 + FUSE 守卫通过（systemd `juicefs-ol-mount` active）后才能 deploy，否则 fail-closed 拒绝；Mac 侧 context `ubuntu-home` 已预创建（2026-10-13）
- ⚠️ jfs-ol 挂载体**留 systemd 不进 swarm**（2026-10-13 结论：stack deploy 忽略 privileged/devices/security_opt + docker-default apparmor 挡 mount syscall，详见 AGENTS.md；`juicefs/stack.yml` 仅是就绪工件，勿部署）

## PG 高可用（2026-10-24，Spilo + etcd，已演练）

- **组件**（都是官方镜像，未自建）：
  - etcd v3.5.21（`quay.nju.edu.cn/coreos/etcd`）：3 节点 `docker run --network host`，ubuntu `/docker-data/etcd`、ubuntu-home `/var/lib/etcd`、Mac 命名卷 `etcd-data`，peer/client 都走 Tailscale IP
  - Spilo `ghcr.nju.edu.cn/zalando/spilo-17:4.0-p3`（Patroni 4.0.4 + PG17.5）：每栈 `pg-a`（钉 ubuntu，`/docker-data/<stack>/pg-a`）和 `pg-b`（钉 ubuntu-home，`/var/lib/patroni/<stack>`，ext4；**不能放 NTFS**——chmod/属主不生效）
  - haproxy 3.0（官方）：沿用原服务名（`buzz_postgres` / `multica_postgres` / `lobehub_postgresql`），2 副本分在两节点，`httpchk GET /primary` 只转发给主库；配置在 `nodes/pg-haproxy.cfg`，以 swarm config 下发
- **栈**：buzz、multica、lobehub。应用 DSN 都不变。lobehub 原来用 ParadeDB pg_search，Spilo 里没有这个扩展，改用官方 `FTS_SEARCH_PROVIDER=pg_like`，BM25 索引迁移时剔除
- **演练（2026-10-24）**：停掉主库成员后约 10s 由对端自动升主，haproxy 跟随，入口可写；旧主回来后自动 `pg_rewind` 降为副本 streaming。buzz、multica 都验证过
- **时间线分叉时**：副本报 `requested starting point ... is not in this server's history` 一直 starting，执行 `patronictl reinit <scope> <member> --force` 重做 basebackup
- **查看状态**：`docker exec <任一 pg 容器> patronictl list`，应该 1 Leader + 1 Replica streaming；ubuntu-home 的 boot-audit 开机自动检查（同时查 etcd 3/3）
- 迁移前的逻辑备份：ubuntu `/docker-data/backup-pg-20261024/*-final-20261024.dump`；ubuntu-home 上旧 standby 容器已停，改名 `*-postgres-standby-retired-20261024`，数据在 `/var/lib/<stack>-postgres` 保留作冷备
- litellm / cumora / omnigent 三个孤儿后备库（主库服务已停，没有源可复制）2026-10-25 连容器带 `/var/lib/<stack>-postgres` 一起删除；主库数据仍在 ubuntu `/docker-data/<stack>/postgres`

## ⚠️ 禁止自动 leave/rejoin（2026-10-25 事故）

- Mac 上有个 launchd `com.liu.swarm-watchdog`（`~/swarm-watchdog.sh`，每 5 分钟跑一次）：发现节点 Down 就 ssh 过去执行 `swarm leave --force` 再以 worker 身份 join。2026-10-24 晚 Mac 短暂失联，raft 选不出主，ubuntu-home 被判 Down；之后每 5 分钟被 leave+join 一次，结果 **manager 被降成 worker，留下 7 条僵尸节点记录，Patroni 成员被反复杀，buzz 出现时间线分叉**
- 处理：plist 已改名 `.disabled-20261025` 停用；僵尸节点已 `node rm`；ubuntu-home 以 manager 身份重新加入，并补回 label `role=compute tier=secondary`，orbstack 恢复 Drain
- 第二个坑：watchdog join 时没带 `--advertise-addr`，ubuntu-home 的 raft 地址变成 `127.0.0.1:2377`（manager 在 OrbStack VM 里，看到的源地址被 NAT 了）。之后再 promote，本地 raft 是空的（`voters=()`），一直报 `The swarm does not have a leader`，重启 dockerd 也恢复不了。**manager 一律用下面的命令加入，并确认 `docker node inspect <id> --format '{{.ManagerStatus.Addr}}'` 是 TS IP**：
  `docker swarm join --token <manager-token> --advertise-addr <本机TS IP> --listen-addr <本机TS IP>:2377 --data-path-addr <本机TS IP> 100.123.159.113:2377`
- **规则**：swarm 节点 Down 只报警，不能自动 leave。leave 会丢掉节点身份、manager 角色和 label，正在运行的任务全被重建。网络抖动导致的 Down 会自己恢复

## P0 漂移演练记录（2026-10-10，已闭环）

- 演练路径：`docker node update --availability drain ubuntu` → 9 个 P0 服务 `service update --constraint-rm node.labels.tier==primary` → 全部漂 orbstack → uncordon → `stack.sh` 重部署恢复约束与镜像
- 结果：**9/9 P0 漂 Mac Running**（cloudflared 2/2、ai-gateway、omniroute×2、openviking、tencentdb×3、memos-plugin），mesh 端口验证通过；恢复后全栈 34 service 回 ubuntu Running，域名全绿
- 前置缺口（演练前修复）：Mac VM 预建 `/docker-data/*` 路径、omniroute redis dump.rdb + 真数据同步、tencentdb 凭证布放、openviking retag
- 遗留风险：openviking 在 Mac 曾死于 exit 135（SIGBUS，疑 FUSE）；Mac mesh 跨节点转发失效（见坑）——**真实故障漂移后 Mac 侧入站需人工介入**

## GPU 服务（Engine 29 实战，2026-11-20）

swarm 对 GPU 的支持现状与唯一可行路径，探针实测两轮。

### swarm 丢弃 GPU 字段（实测）

| 尝试 | 结果 |
|---|---|
| `docker service create --generic-resource "gpu=1"` | 任务 Pending：无节点有 generic resources（daemon.json 需 node-generic-resources，未配） |
| compose `reservations.devices`（CDI `nvidia.com/gpu=all`） | schema 接受、服务创建成功，但 `.Spec.TaskTemplate.ContainerSpec.Devices` → `map has no entry for key "Devices"`——渲染层静默丢弃 |
| Swarm API 直发 `ContainerSpec.Devices`（CDI） | mini-server 上限 API 1.52，201 Created 但任务容器无 GPU（无 /dev/nvidia*、无 libcuda） |
| Swarm API 直发 `ContainerSpec.DeviceRequests` | 同上，API 收下但调度层不落地 |

结论：**Engine 29 的 swarm 调度层不透传任何 GPU 字段**（API 兼容接受但执行丢弃）。

### 唯一可行路径：节点 default-runtime + env 注入

1. 节点 `/etc/docker/daemon.json` 加 `"default-runtime": "nvidia"`（需已有 `runtimes.nvidia`；本节点 nvidia-container-runtime 来自 nvidia-container-toolkit，路径 `/usr/bin/nvidia-container-runtime`）。
2. `sudo systemctl restart sh.brew.docker-engine`（brew dockerd；重启停全部容器：swarm 服务自动恢复，unless-stopped 容器也会拉起，仅手工 stop 的不拉）。
3. 服务 env `NVIDIA_VISIBLE_DEVICES=all` + `NVIDIA_DRIVER_CAPABILITIES=compute,utility`：任务模板不指定 runtime → 用节点默认 runtime（nvidia-container-runtime 按 env 注入设备）。实测 `docker run` 不带任何 GPU 参数即可 `nvidia-smi -L` 认出 1050 Ti。

> 验证：重启后 `docker run --rm nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi -L`。

### 镜像拉取绕墙（swarm 拉镜像不走 daemon mirror）

swarm 任务拉镜像**不走 daemon mirror**，直连 docker.io 被墙。`docker pull` 走 docker.1ms.run mirror 也有坑：某层返回损坏数据报 `invalid input: magic number mismatch`，重试无用（mirror 缓存坏层）。绕行路径（零 dockerd 重启）：

1. **skopeo → daocloud**：`skopeo copy docker://docker.m.daocloud.io/<img> docker-daemon:<img>`，token 端点是 `https://m.daocloud.io/auth/token`。注意 skopeo 单层卡死风险（无流量挂着），跑 supervisor 循环。
2. **手写 curl 拉 blobs → OCI layout → skopeo 本地导入**（skopeo 不稳时的兜底，本次最终路径）：
   - blob GET 是 **307 重定向**到 R2（`image-mirror.r2.daocloud.vip`），**curl 必须加 `-L`**，否则静默存下 307 页面（尺寸对、sha256 错——校验必跑）。
   - 拉取脚本要点：token 握手、manifest 解析（config+layers）、`curl -sL -C -` 断点续传 + 无限重试 + 4 并行、单 blob 失败跳过不中止、末尾逐 blob sha256 校验。
   - 组装：`oci-layout` + `index.json`（manifest 本体按 digest 入 blobs/）→ `skopeo copy oci:<dir>:<tag> docker-daemon:<img>`。
   - 实测 6GiB 压缩 → 21.3GB 镜像（xinference 全量镜像捆绑 vLLM/SGLang/llama.cpp 四套引擎 + conda 全家桶，正常膨胀比）。

### 相关栈现状（2026-11-20）

- **已入 swarm**：deepseek-harness（实机 dsh-web 对齐，0.2.1-rc.5 数据卷 + start-only.sh）、etcd-home（host 网络栈 external host-net）、jfs-sentinel-home（同 host 网络）——三栈均钉 `tier == secondary`、`--resolve-image=never` 部署、容器 healthy。
- **etcd healthcheck 教训**：etcd 镜像是 distroless（无 sh），`CMD-SHELL` 永远失败 → swarm 反复轮换任务（exit 0 优雅退出）。必须用 CMD exec 数组形式。
- **xinference 栈已下线清理**（GTX 1050 Ti 4GB Pascal 跑不动大模型 + 镜像 21.3GB 不划算；GPU 穿透经验保留在本节，栈文件不入库）
- **llama-embed 栈上线（2026-11-21）**：Qwen3-Embedding-0.6B Q8_0（CPU，8081）作 OV embedding 后端，替代镜像内 bge-small（同 512 维，质量代差提升）。详見 `llama-embed/stack.yml` 头部注释。要点：
  - 降维走 MRL：OV litellm embedder 内置 `vector[:dimension]` 截断，`dimension: 512` 直接兼容旧 collection 免重建；换模型/维度后存量向量用 `POST /api/v1/content/reindex {"uri":"viking://","mode":"vectors_only","recursive":true}` 异步重嵌
  - litellm 硬性要求非空 api_key（占位值即可，llama-server 未设 --api-key 忽略之）
  - CPU 嵌入吞吐实测：双 slot 并行约 90-115 tok/s（pp），单条短文本 ~250ms

### Manager 失联连锁故障（2026-11-21 实踩）

fdq-server（当时唯一 Leader）掉线一天，连锁后果比预期深：

1. **Cloudflare tunnel 断**：openviking 公网域名报 CF 1033；内网 1933 host 端口不受影响，管理面改走 Tailscale IP 直连
2. **存留节点 overlay 数据面坏死**：本节点所有**新建**容器（含 service update --force 重建的、docker run 中立测试容器）在 svcnet 上双向不通（老容器如 magpie 仍正常，极具迷惑性）；dns 解析正常但 TCP 全部超时。根因：dockerd memberlist/agent 会话指向已死 manager（日志 `Failed to join memberlist ... 7946: i/o timeout` + `agent: session failed`），overlay 沙箱编程失效
3. **修复三步**（缺一不可）：① 可存 manager 上 `docker node promote <存活节点>` 恢复 quorum（raft 自动选新 Leader）；② `systemctl restart sh.brew.docker-engine` 重建沙箱与会话；③ **节点以新 ID 重新注册后标签全丢**，需重新 `docker node update --label-add tier=secondary <新节点ID>`，否则按标签钉节点的服务全部 Pending（`no suitable node`）
4. **识别特征**：容器内 `curl` 服务 DNS/任务 IP 全部 `HTTP 000` 连接超时 + dockerd 日志 memberlist timeout → 先查 manager 存活（`docker node ls` 在存节点上看 ManagerStatus），不要在容器/网络层兕圈子
