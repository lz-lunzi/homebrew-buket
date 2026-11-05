# juicefs — jfs-ol 分布式文件系统（唯一 juicefs 线）

**一个文件系统，一个目录。** 2026-10-13 把原 `juicefs-ubuntu/` + `juicefs-mac/` 并入本目录；
旧 Mac 原生栈（juicefs-fs）同日退役（见文末存档）。

POSIX 挂载网盘的最终解：**JuiceFS 的元数据一致性由 Redis 事务保证，对象存储只需 dumb 的
list/get/put/del**——恰好是 openlist S3 网关有的。zerofs 路线（依赖 S3 条件写）已死刑，
见 `zerofs/README.md`。

## 元数据 redis sentinel HA（2026-10-17 搭建；2026-10-24 TS 换号后按现状重写）

| 组件 | 位置 | 角色/端口 |
|---|---|---|
| `jfs-redis-ubuntu` | ubuntu（`docker run`，host net :6390，AOF `/docker-data/juicefs/redis`） | **master**；已 `config set masterauth`（被降级后能回连新主） |
| `jfs-redis-replica` | Mac（compose，`100.123.159.113:6390`） | replica，`replica-announce-ip 100.123.159.113` |
| `jfs-sentinel` | ubuntu（`docker run`，host net :26379） | sentinel |
| `jfs-sentinel-mac` | Mac（`100.123.159.113:26379`） | sentinel |
| `jfs-sentinel-home` | ubuntu-home（`docker run --network host`，`/mnt/ssd/CloudStorage/Virtual/jfs-sentinel-home/sentinel.conf`，`bind 127.0.0.1 100.100.36.90`） | sentinel，2026-10-24 补第三票 |

- 3 个 sentinel，quorum 2，down-after 5s，failover-timeout 60s；**任意 1 台宕机都能自动 failover**（之前只有 2 票，ubuntu 宕机就选不出新主）。检查：`sentinel ckquorum jfs-master` 应返回 `OK 3 usable Sentinels`；ubuntu-home 的 `boot-audit` 每次开机都会查
- 当前只有 Mac 上 1 个 replica：ubuntu 宕机时元数据切到 Mac，不会丢；Mac 宕机时 master 继续服务，但没有备份副本
- ⚠️ **待办（等用户定时间）**：ubuntu 的 `juicefs-ol-mount` 当前进程是 10-22 启动的，**直连** `127.0.0.1:6390`。在它重启之前，一旦发生 failover，ubuntu 侧会写入 IO error。下次启动要用的 `wrapper.sh` 已改好（2026-10-25：sentinel URL 带 3 票，用 `juicefs status` 实测连通），进程本身还没重启。重启步骤：
  1. 窗口内先停写：`multica_backend`、`lobehub_searxng` 暂停（Mac 上 `rebuild-dependents.sh list` 可看全部依赖；`openviking` 当前 0/1，可忽略）
  2. ubuntu：`sudo systemctl restart juicefs-ol-mount`，确认 `mountpoint /docker-data/jfs-ol` 成功、`ps` 里的挂载参数是 `jfs-master,...` 而不是 `127.0.0.1:6390`
  3. Mac 看门狗 `rebuild-dependents.sh check`（cron 每分钟）发现挂载 ID 变了，会自动重建依赖服务（ENOTCONN 修复）；也可以手动 `rebuild-dependents.sh run`
  4. 验证：依赖服务都 Running/healthy，`juicefs/failover.sh status` 显示 replica `master_link_status:up`
- 2026-10-25 修复：`failover.sh` / `rebuild-dependents.sh` 原来写的是 TS 换号前的旧 IP（100.113.73.61 / 100.110.114.21），看门狗一直读不到挂载 ID，openlist 冷备 10-22 起一直失败；已改成新 IP，`failover.sh` 的 redis-cli 补上认证（密码从 replica 容器参数读取，不入库）。`status`、`sync-openlist`、`list`、`check` 都实测通过

- **挂载必须走 sentinel URL**：`redis://:PASS@jfs-master,<host>:26379,.../1` + env `SENTINEL_PASSWORD`（ubuntu-home 写在 systemd unit 里，ubuntu 经 `/home/zhangliu/fixjfs/wrapper.sh`；主机名一律用 MagicDNS FQDN）。直连 6390 的挂载在 failover 后全栈写 IO error（2026-10-17~20 实踩 3 天）
- 任何重建 6390 的操作都会触发 failover；事后**必须**核 6390 是否 `role:master`

## 架构

```
ubuntu-1（主，2026-10-09）:
  消费容器 ──bind──▶ /docker-data/jfs-ol（FUSE，systemd: juicefs-ol-mount）
                        │ 元数据 redis://127.0.0.1:6390/1（jfs-redis-ubuntu 容器，AOF）
                        │ 数据块 ──▶ 127.0.0.1:5246（openlist u1 S3 网关，bucket posix-test → /ali/jfs-ol）
                        ▼
                     阿里云盘（AliyundriveOpen，配置经 API 从 Mac 主实例迁移）
ubuntu-home（后备，2026-10-12）:
  同挂 /docker-data/jfs-ol（systemd）；元数据 ──Tailscale──▶ 100.113.73.61:6390/1
  数据块 ──▶ jfs-s3bridge（socat 127.0.0.1:5246 → 100.113.73.61:5246）──▶ 阿里云盘
Mac mini（P0 漂移兜底，docker-compose.mac.yml）:
  swarm 任务 ──bind──▶ /docker-data/jfs-ol（OrbStack VM 内 FUSE 容器，rshared 传播回 VM 挂载树）
                        │ 元数据 ──Tailscale──▶ 100.113.73.61:6390/1
                        │ 数据块 ──Tailscale──▶ 100.113.73.61:5246 ──▶ 阿里云盘
```

**元数据（redis）和数据（S3→网盘）全局只有一份**，三个节点是同一文件系统的三个挂载点。

## 文件清单（按节点/用途分文件，不再按节点分目录）

| 文件 | 用途 |
|---|---|
| `docker-compose.yml` | ubuntu 侧：`jfs-redis-ubuntu` 元数据容器。部署 `nodes/deploy.sh ubuntu-1 juicefs up`（数据 `/docker-data/juicefs/redis`） |
| `systemd/juicefs-ol-mount.service` | ubuntu-1 主挂载 systemd 单元**仓库副本**（live 在节点 `/etc/systemd/system/`，变更需同步节点 + `systemctl daemon-reload && restart`） |
| `docker-compose.mac.yml` | Mac 侧本地 compose（**非 swarm**，基建层）：vm-dir / jfs-ol-mount / jfs-redis-replica / openlist-standby(profile failover) / jfs-ol-mount-local(profile failover) |
| `stack.yml` | swarm 版挂载编排，**2026-10-13 实测无法部署**（apparmor 挡 mount，见「swarm 化尝试」），留作就绪工件 |
| `rebuild-dependents.sh` | 挂载重建看门狗+重建器：Mac cron 每分钟检测宿主 mount ID 变化 → 自动 `--no-resolve-image` 强制重建全部 bind jfs-ol 的 swarm 服务 |
| `failover.sh` | Mac 兜底切换：`status` / `to-mac` / `failback` / `sync-openlist`（cron 每 30 分钟） |
| `cache/` `redis-replica/` `openlist-standby/` `.mount-id` | Mac 本地运行时数据（gitignored，勿入库） |

## 组件

| 组件 | 端口/路径 | 管理 |
|---|---|---|
| jfs-redis-ubuntu | 127.0.0.1:6390（+ Tailscale IP 双绑） | `nodes/deploy.sh ubuntu-1 juicefs up` |
| juicefs 挂载 | /docker-data/jfs-ol | systemd `juicefs-ol-mount` |
| juicefs 二进制 | /usr/local/bin/juicefs | v1.4.1，GitHub release 经 gh-proxy 下载 |

## 为什么一个节点一个挂载（不是"一个节点一份配置"的漂移）

JuiceFS 挂载是**宿主内核级 FUSE**，不是容器——swarm 能调度容器，调度不了宿主挂载。任何节点的
容器要 bind `/docker-data/jfs-ol/<svc>`，该节点宿主就必须自己挂上；这和同一个 NFS export 被多台
机器挂载同性质。机制差异由宿主形态决定：ubuntu 裸机用 systemd（不依赖 docker，最稳）；Mac 是
OrbStack VM、VM 内无 systemd，用 compose + `privileged` + `bind-propagation: rshared` 把 FUSE
挂载传播回 VM 挂载树（2026-10-10 实测唯一可行模式，命名卷默认 rprivate 不传播）。

## 部署与运维

```bash
# ubuntu-1 元数据容器（redis）
nodes/deploy.sh ubuntu-1 juicefs up
# ubuntu-1 主挂载：单元副本在 systemd/，同步到节点后
#   sudo cp systemd/juicefs-ol-mount.service /etc/systemd/system/ && sudo systemctl daemon-reload
#   sudo systemctl enable --now juicefs-ol-mount
# 启动前/部署任何 bind jfs-ol 的栈前确认：systemctl is-active juicefs-ol-mount

# Mac 侧（P0 漂移前才拉；常态无 Mac 任务时无需挂载）
docker compose -f juicefs/docker-compose.mac.yml up -d
juicefs/failover.sh status        # 主从/挂载/冷备状态
juicefs/failover.sh to-mac        # ubuntu 故障人工切换（输 yes 确认）
juicefs/failover.sh failback      # ubuntu 恢复后切回
```

- 冷备 cron：`*/30 * * * * .../juicefs/failover.sh sync-openlist`（openlist data 仅 ~1.7M；阿里云盘 refresh_token 会轮换，冷备时效决定 failover 后网盘挂载是否有效）
- failback 会把 failover 期间 Mac 上的元数据写回 ubuntu redis（反向主从），**期间不要并行写 jfs-ol**
- swarm 栈部署有 FUSE 守卫（`nodes/stack.sh`）：目标节点 FUSE 未 active 直接中止，防 bind 落空目录
- **挂载重建看门狗（2026-10-13）**：`rebuild-dependents.sh check` 由 Mac cron 每分钟运行——检测 ubuntu-1 宿主 `/docker-data/jfs-ol` 的 mount ID 变化（每次重挂都变），变了就自动 `docker service update --force --no-resolve-image` 重建全部 29 个依赖服务（排除挂载服务自身防循环，带 30 分钟超龄锁）。**这把「重挂→ENOTCONN→18h 静默故障」变成分钟级自愈**：今后 `systemctl restart juicefs-ol-mount` 或挂载崩溃重启，无需人工记得重建容器。手工立即重建：`juicefs/rebuild-dependents.sh run`；列表核对：`list`

## swarm 化尝试与结论（2026-10-13，结论：**暂不可行，挂载留 systemd**）

目标：把 FUSE 挂载也搬进 swarm（`stack.yml` → `stack.sh juicefs deploy ubuntu`），与其它服务同管理。**机制侧全部实测通过**，被平台能力挡住：

| 验证项 | 结果 |
|---|---|
| 容器内 FUSE + rshared 传播回宿主（docker run 实测，/tmp 临时挂载点） | ✅ 宿主可见、文件一致 |
| `--bucket` 覆盖元数据固化的 127.0.0.1 端点（跨网段） | ✅ |
| `cap_add: SYS_ADMIN` + `/dev/fuse` + `apparmor=unconfined`（docker run） | ✅ 挂载成功 |
| `cap_add: SYS_ADMIN` + device，默认 apparmor | ❌ mount 被 docker-default apparmor profile 挡 → go-fuse 回落 fusermount → alpine 无此二进制 → FATAL |
| `stack deploy` 承载上述配置 | ❌ **stack deploy 忽略 privileged / devices / security_opt**（启动即警告 "Ignoring unsupported options"）；`cap_add` 支持 |
| `docker service create` 承载 | ❌ CLI 无 `--security-opt` / `--device`（swarm 服务根本逃不出 apparmor  confinement） |

**根因**：swarm 服务的 compose 子集不含 privileged/devices/security_opt，而 FUSE mount 系统调用必须 `apparmor=unconfined`（或改宿主 docker-default profile，影响全节点全部容器，安全代价过大，不做）。
**结论**：主挂载继续跑 ubuntu-1 systemd（宿主级、不依赖 docker，本就最稳）；`stack.yml` 保留为就绪工件——待 swarm 支持这些选项或节点 apparmor 策略调整后，按 cutover 顺序（停 systemd → deploy → rebuild）即可切换。redis 同理不进栈（端口精确绑定需求，见上）。
**切了也不白切**：本次沉淀的 `rebuild-dependents.sh` 看门狗已部署（Mac cron），systemd 挂载的任何重启都自动重建依赖容器——原 18h 故障模式已闭环。

## 验证（2026-10-09 全通过）

- format / 挂载 / 写读追加 / 重命名 / 删除 ✅
- 32MB md5 一致性 ✅；并发双写互不干扰 ✅
- umount → 重挂载文件与内容完好 ✅
- redis 容器重启（AOF）元数据不丢、挂载自动恢复 ✅
- openlist 侧 4MB chunk 对象正常落盘 ✅
- 跨机（2026-10-12，ubuntu-1 ↔ ubuntu-home ↔ Mac）：双向写读互见、md5 一致 ✅

## 网盘链路接通（2026-10-09）

- 阿里云盘 AliyundriveOpen 配置经 admin API 从 Mac 主实例迁到 u1（`/admin/storage/get` → `create`，免扫码），status=work
- **refresh_token 两实例共用后各自轮换分叉，实测不互踢**（两侧强制 refresh 均正常），旧担忧排除
- bucket `posix-test` 映射从 `/s3posix` 改到 `/ali/jfs-ol`（settings group 9 的 `s3_buckets`），重启 openlist 生效，JuiceFS 侧无需重 format
- 端到端实测：挂载点写 32MB → md5 一致 → 网盘侧 8 对象 32MB 落盘 ✅；同步上传吞吐 ~1-2.7 MB/s（阿里云盘 API 瓶颈，非跨机链路）

## 本地缓存与 writeback（2026-10-12 调研，2026-10-13 生产调优）

JuiceFS 原生支持「本地缓冲 + 后台云端」，关键选项：`--writeback`（块先落本地 staging、后台上传，官方警告掉电丢未上传块）、`--cache-dir`/`--cache-size`（读缓存）、`--upload-delay`/`--upload-hours`、`--writeback-threshold-size`。

**实测对比**（同 volume 第二挂载点，临时挂载后已清理）：

| 写路径 | 64MB 耗时 | 吞吐 |
|---|---|---|
| 同步上传（无参数） | 34s | ~986 kB/s（网盘 API 瓶颈） |
| `--writeback` | 0.32s | ~209 MB/s（本地盘速度） |

**生产现状（2026-10-13 07:16 UTC 起，live 实测）**：ubuntu-1 挂载**带**
`--writeback --cache-dir /docker-data/jfs-cache --cache-size 100G --max-uploads 32 --buffer-size 1024`。
启用原因：BlockSize=4096 小对象泛滥（1MB 文件=256 个对象），默认 max-uploads=20 + buffer 300M 追不上产出
→ rawstaging 积压 4.8G/43.8 万文件、PUT 大面积 context canceled；提高上传并发与写缓冲缓解。
**staging 是"云盘尚无副本"的唯一持有者，需监控（>20G 告警）防缓存淘汰/磁盘单点丢失**。
（同日 earlier 曾拍板"生产不用 writeback"，已被本次调优取代；跨机读 staged 块 I/O error 的风险仍在——
Mac/ubuntu-home 跨机挂载同一 volume 读到未上传块会 error，故两处挂载均不开 writeback。）

## 跨机挂载 ubuntu-home（2026-10-12 部署，后备基石）

| 组件 | 说明 |
|---|---|
| `jfs-s3bridge.service` | socat TCP-LISTEN:5246,bind=127.0.0.1,fork → 100.113.73.61:5246；存在原因是**元数据里 S3 endpoint 固定为 `http://127.0.0.1:5246/posix-test`**，客户端无法命令行覆盖，跨机只能本地桥接 |
| `juicefs-ol-mount.service` | `juicefs mount --foreground redis://100.113.73.61:6390/1 /docker-data/jfs-ol`；**刻意不开 --writeback**（避免跨机读 staged 块 I/O error）；**刻意不开 --cache-dir/--cache-size**（缓存坑见下） |
| juicefs 二进制 | 1.4.1，自 ubuntu-1 `/usr/local/bin/juicefs` 中转（版本精确一致） |

**验证（2026-10-12）**：双向写读互见、md5 一致（u1 写 16MB 在 home 读 md5 一致；home 写 32MB 33s ≈ 1MB/s）；
u1 writeback staged 块上传后跨机读正常；restart 后数据完好。

**坑**：
- **`--cache-dir` 缓存参数致跨机读静默数据损坏（2026-10-12 实测定位）**：带 `--cache-dir /docker-data/jfs-cache --cache-size 10G` 时读同文件同区间四次得四个不同 md5（含空读，无任何报错）；去掉后三次连读稳定等于 u1 侧基准值。JuiceFS 1.4.1 疑似 bug（读失败/重试时缓存落入坏数据），跨机慢链路易触发。**ubuntu-home 挂载禁用一切缓存参数**；u1 读异常时优先怀疑缓存参数
- **restart 后 stale FUSE 挂载**：umount 不干净时 `mount` 残留条目但 `ls` 报 `Transport endpoint is not connected`，`ExecStartPre` 的 `mkdir -p` 碰 stale 挂载点报 Already exists 失败 → restart 循环。修复：unit 加 `ExecStartPre=-/bin/sh -c "fusermount3 -u /docker-data/jfs-ol 2>/dev/null || umount -l /docker-data/jfs-ol 2>/dev/null || true"`（前缀 `-` 容错）。ubuntu-1 的 unit 无此行，有同样隐患
- **跨机 uid 映射**：home 侧 liu(uid 1000) 写的文件在 u1 侧显示为 ubuntu 属主；跨机测试写文件用 sudo/root 统一属主
- 跨机写 ~1MB/s（叠加 Tailscale + 网盘 API 双瓶颈），跨机读更慢——只适合后备/冷数据，不是双活共享存储
- **后备语义缺口**：元数据 redis 与 S3 网关均在 ubuntu-1——ubuntu-1 整机故障时本挂载同样不可用，真容错需元数据/数据面去 ubuntu-1 依赖（待后续）
- 2026-10-13 核实：`jfs-s3bridge` systemd **inactive**——ubuntu-home 后备挂载当前未连，需要时手动起

## 坑（踩过）

- **Redis 必须开 AOF**（compose 已配 `--appendonly yes`）：默认 RDB 下 format 元数据不落盘；且 Redis 7 开 AOF 后启动**不会**从 RDB fallback 加载——迁移时元数据全丢（曾实际发生，幸为空测试盘，重 format 修复）
- AK/SK 在 `juicefs format` 时注入元数据（加密存 redis），仓库与 systemd 单元均无明文
- systemd 单元无需 sudo 常驻密码，mount 用 `--foreground` + `Restart=on-failure`
- **阿里云盘 `openFile/create` 偶发 `context deadline exceeded`**：单次重试即成功，属网盘 API 链路抖动，非配置问题；大流量归档同步下会被放大，写 jfs 的批量任务应容忍重试
- **带宽竞争**：挂载点与 openlist 同在 ubuntu，吞吐瓶颈全在网盘 API。任何经 ssh 推来的大归档同步（如 rsync 写 `jfs-ol/archive/`）会直接挤占全部写带宽——跑大同步前确认无其它服务在写 jfs
- **重挂会作废现存容器的 bind 挂载（2026-10-13 实锤，18h 故障根因）**：`systemctl restart juicefs-ol-mount`（umount+remount）后，所有在该时刻**之前**创建、bind 了 `/docker-data/jfs-ol/...` 的容器（含 swarm task）仍持有旧 FUSE superblock，对其下路径的任何 I/O 返回 `ENOTCONN`——**宿主 `ls` 正常、容器内死**，症状隐蔽、极易误判。**重挂后必须重建全部依赖容器**：swarm `docker service update --force <svc>`；task 已 Failed/Complete 但进程仍活着的孤儿容器需 `docker rm -f` 单独清。实例：2026-10-13 9router 登录页 500（`/app/data` 死）、cumora_redis cwd `/data` 起不来、共 19 容器；重启挂载时务必同步规划重建窗口
- **热写服务勿上 jfs**：判定标准看写频率而非数据大小——hermes（sqlite + cron + gateway state）2026-10-11 评估后维持不上 jfs

## 建议用法

- 适合：冷数据/备份/归档类写入、跨机共享大文件的中转
- 不适合：数据库/高频随机写——元数据在本地 redis 很快，但每个 4MB block 都走网盘 API，写放大下吞吐受限；热数据仍走本地盘（直接 bind mount）
- JuiceFS block 4MB < 5GB，不走 multipart，S3 网关 multipart 兼容性疑虑不构成问题

## P3 服务数据卷接入（2026-10-09 定案）

纯文件类服务 yml 数据卷已统一切到 `/docker-data/jfs-ol/<service>/...`，部署 ubuntu-1 即数据落网盘：

- **已切**：octop、dario、openhands、paseo、youtu-agent、orca、bifrost、llm-mux、openbot（workspace/profiles）、paperclip（data/instance）、hermes、openclaw（workspace）、bitwarden、9router 等（以各 stack.yml 实际 bind 为准）
- **不切**：cliproxyapi（auths 是 OAuth 凭证，不上第三方网盘）、openbot/paperclip 的 postgres（热写留 ubuntu 本地盘 `/docker-data/<service>/`）、buzz/lobehub/litellm（纯数据库栈）、proxy/ngrok（无数据卷）
- **启动顺序**：容器 bind mount `/docker-data/jfs-ol` 时若 FUSE 未挂上会 bind 到空目录（数据落本地空目录、语义漂移）——`juicefs-ol-mount` 是 systemd multi-user 且挂载快，开机竞态风险低，但按需启动前应 `systemctl is-active juicefs-ol-mount` 确认（stack.sh 已做 fail-closed 守卫）
- **跨节点注意**：`/docker-data/jfs-ol` 已在 ubuntu-1 和 ubuntu-home 双节点挂载（同一文件系统）；Mac 仅当 `docker-compose.mac.yml` 栈起着才有此路径（P0 漂移兜底用）

## 旧 juicefs-fs 栈退役记录（2026-10-13，存档）

原 `juicefs/` 目录内容是旧 Mac 原生栈：JuiceFS v1.3.1 本地镜像 + 元数据 omniroute-redis db2 +
对象存储 buzz-minio + 命名卷 `juicefs-fs`。退役前核实**零活跃消费者**（bitwarden/omniroute 均早迁
jfs-ol，rustfs 用本地 `./data`，fs 内仅剩 `work-sym/qlib_data` 187.4M + 2 个测试文件）。

- **已执行**：`juicefs-mount` 容器移除；`buzz-minio`、`omniroute-redis`（Mac compose 实例）停止
- **数据保留可回滚**：minio bucket `juicefs`（`buzz/data/minio`）、redis dump.rdb（`omniroute/data/redis`，含 db2）、`juicefs-fs` 命名卷
- **回滚配置**：旧 compose 在 git history（`git log --oneline -- juicefs/docker-compose.yml` 取退役前版本）；回滚顺序：omniroute compose up → buzz minio up → 旧 juicefs compose up
- 本目录自此只承载 jfs-ol 一条线

## ⚠️ 冷对象读 404（2026-10-25 排查，长期存在）

- 现象：jfs-ol 上部分老文件读取返回 `EIO`（宿主 `cat` 直接 `Input/output error`，约 13s 超时）；同一时间新写入的文件读写正常。抽样 100 个非 trash 文件，约六成可读、四成 EIO。
- 证据：openlist 日志里 `failed get /ali/jfs-ol/jfs-ol-test/chunks/...: object not found` 从 **2026-10-11** 起成批出现（当日 1421 条，之后每天几万到十几万条），不是本次改动造成；更早的记录里同路径报的是 `/s3posix/jfs-ol-test/...`，说明桶 `posix-test` 的后端映射从本地 `s3posix` 改成 `/ali/jfs-ol` 之后，改造前写入的老 chunk 查不到。
- 影响实例：octop 的 `data/config.json`（1002B，10-12 写入）读不了，容器启动即崩，`octop.r9zbjcb.dpdns.org` 一直 502。处置：坏的 config.json 改名 `config.json.corrupt-20261025` 让 octop 重建（主库 `octop.db` 可读，数据没丢），服务已恢复。
- 待办：① 确认阿里云盘 `/ali/jfs-ol/jfs-ol-test/chunks` 下老 chunk 是否还在（可能在回收站，10 天有效）；② 修复前不要把 jfs-ol 当唯一副本，重要数据留本地盘或 S3；③ 核对各服务是否有读老文件失败（`.trash/` 下失败属正常）。


## Anti-drift 2026-10-30

- Meta Sentinel：**已移除 liumac-mini**；存活票 = ubuntu (`100.82.246.114:26379`) + ubuntu-home (`100.100.36.90:26379`)，quorum 2。
- 挂载 URL（下次 `juicefs-ol-mount` 重启生效；**当前未强行 remount**，以免打断 OV/Magpie）：ubuntu wrapper + UH drop-in 改为 `jfs-master,ubuntu…,ubuntu-home…,deciding-piglet-mp…`（piglet 第三票待其 TS/SSH 恢复后 `docker run` 补齐）。
- Mac redis replica 已 s_down；RESET 后 known-replica 清空——后续可在 UH 或 piglet 补 replica。
