# AGENTS.md 历史归档（2026-11-05 梳理前版本）

> **状态：历史快照 / 事故复盘，不作为当前事实依据。**
> 现行规则与索引见 `../AGENTS.md`；配置细则见 `../.rules/rules.md`；单服务现状见各服务 `README.md` / `stack.yml`。
> 本文件仅作整改过程、事故复盘与历史运行位置的留痕，含大量已失效信息，**不要据此判断当前状态**。

## 已知失效内容（2026-11-05 梳理时确认）

- **路径**：`/Users/liu/Code/docker-service` → 现为 `Container/docker_service/`（项目相对路径，外层 git 仓库跨项目接管）。
- **源码目录**：`cumora/src-repo`、`open-connector/cf-workers-src`、`nanomuse/src`、`opendots/src`、`openmuse/src`、`youtu-agent/src`、`octop/src`、`*/node_modules` 已于 2026-11-05 移出工作区，历史描述里的「源码在 src/」「cd src && git pull && docker compose up -d --build」均已作废。
- **本地镜像**：`rustfs:local`、`cumora-server:local`、`nanomuse:local`、`opendots:local`、`openmuse-*:local`、`penguin-harness:local`、`vicoa-*:local`、`memos-plugin:local`、`omnigent-pgbouncer:local`、`juicefs:local` 为按本栈定制构建的存量，违反「只用在线镜像」约束，待整改；联网核实结果见下方「在线镜像核实」表。
- **已移除服务**：`litellm/`（2026-10-25 移除）、旧 `juicefs-fs` / Mac 侧 compose 栈、`zerofs/` 均已无消费者；文中相关描述为当时状态。
- **运行位置现状（2026-10-09）**：整节为当日快照，其后 openclaw / hermes / octop / 9router / omniroute 等大量迁移已发生，勿作当前部署依据。
- **存储分层注意事项**：含多条删除线更正与吞吐实测旧值，最终口径一律以现行 `../AGENTS.md` 黑名单/白名单为准。
- **服务索引 / 服务优先级**：逐服务描述含当时端口、镜像、域名，现状以各服务 `stack.yml` 为准。

---

# Docker Service 工作区

## 目录边界：只放编排、不放源码、不用本地构建（2026-11-05 用户定规，强制）

本工作区（现位于 `Container/docker_service/`）**只是部署编排方案**：每服务目录里只应有 `stack.yml`（+ gitignored `stack.override.yml`）、README/规则文档与配置模板，不承载任何构建材料。

- **不存放构建源代码**：不得放入上游源码树或源码快照（`src/`、`src-repo/`、`*-src/`、`*-repo/`、`node_modules/`、`dist/`、`build/`、`Dockerfile*` 等）。要改上游源码、打补丁、看测试，在工作区外独立 checkout；节点侧 `/docker-data/build/*-src/` 属运行现场，不属本仓库。仓库里最多在 README 写一句「上游打了什么补丁、对应哪个在线镜像 tag」。
- **不做本地构建**：不得 `docker build`、不得写 `Dockerfile`、不得在编排里出现 `build:` 段，不得把构建脚本/步骤放进仓库。
- **只用在线镜像**：所有 `image:` 必须指向可从 registry 拉取的在线镜像，写全 `registry/repo:tag` 并固定 tag（官方镜像优先；第三方公开镜像须注明来源）。禁止 `:local`、裸短名、无 tag 镜像；`docker load` / retag 出来的镜像同样不作为部署来源。
- **例外先报用户**：某服务只有本地自建才能跑时，先报用户确认替代方案（优先换在线镜像），确认前不得把源码或构建步骤写入本目录；存量违规项按下方清单整改，**不得新增**。
- **运行时数据也不入库**：`data/`、`*-data/`、`logs/`、`cache/` 仅作 bind mount 目标，保持 gitignored（DB 文件、模型缓存、会话数据一律不入库）。
- **路径一律用项目相对路径（2026-11-05）**：本工作区已由外层 git 仓库跨项目接管，clone 到别处后本机绝对路径即失效。文档、脚本、注释里引用仓库内文件一律写相对仓库根的路径（如 `cumora/stack.yml`），禁止写死 `/Users/...`；确需宿主绝对路径时由运行时（部署脚本 / `$(git rev-parse --show-toplevel)`）解析。

> 与「约定」中 2026-10-24「禁止自建镜像，只用官方镜像」是同一原则；本条把「不存放源码」补成目录边界，并把镜像来源收紧为「在线镜像唯一」。

### 存量违规清单（2026-11-05 盘点，待整改）

- **`:local` 镜像（10 个服务）**：`cumora`(cumora-server)、`juicefs`(Mac compose 白名单)、`memos-plugin`、`nanomuse`(cloud+主)、`omnigent`(pgbouncer)、`opendots`(+browser)、`openmuse`(api/web/browser)、`penguin-harness`、`rustfs`(Mac compose)、`vicoa`(backend+web)。
- **`build:` 段（1 处）**：`orca/docker-compose.yml`（`orca-serve:1.4.188` + `Dockerfile`，P3 停用存量 compose）。
- **源码树（9 处，2026-11-05 已移出）**：全部移至仓库外 `~/Code/docker_service_src_backup/`（1.5G，可逆）。其中 5 处曾入库（`cumora/src-repo` 753、`open-connector/cf-workers-src` 7227、`youtu-agent/src` 538、`openmuse/src` 226、`opendots/src` 195），4 处仅本地残留（`nanomuse/src`、`octop/src`、`memos-plugin/node_modules`、`qm/node_modules`）。编排里只有注释提及源码，无 bind mount 依赖。
- 其余服务均为纯在线镜像，符合本约束。

#### 在线镜像核实（2026-11-05 联网查证）

| 服务 | 查到的在线镜像 | 能否直接替换 |
|---|---|---|
| `rustfs` | `rustfs/rustfs:1.0.0`（官方 GA，Docker Hub） | 结构最接近，但 `command` 参数需按官方镜像校验；属 Mac compose 白名单 |
| `penguin-harness` | `hiyouga/penguinharness:0.2.18`（官方 README / Docker Hub） | 否：官方 7364 / 卷 `/data`，本栈 8318 / `/app/data` + `PENGUIN_HOME` |
| `nanomuse` | `ghcr.io/nano-muse/nanomuse:latest`（+ `-browser`，官方部署文档） | 否：官方单镜像只覆盖 `app`，`relay`(nanomuse-cloud) 为自建中继，无对应镜像 |
| `opendots` / `openmuse` | `ghcr.io/diggerhq/opendots:latest` / `ghcr.io/diggerhq/openmuse:latest`（官方 GHCR） | 否：私有包需 `docker login ghcr.io`（read:packages token），且官方单镜像 vs 本栈 api/web/browser 三服务拆分 |
| `omnigent` pgbouncer | `bitnami/pgbouncer:latest` | 否：官方镜像用 env 生成配置，本栈挂自建 `pgbouncer.ini` / `userlist.txt` |
| `juicefs` | `juicedata/mount:ce-v1.1.2`（官方客户端镜像） | 否：用途不同，本栈是 Mac 侧 FUSE 挂载容器（白名单） |
| `cumora` | 无（GHCR 包 404，上游只发 npm / 桌面端） | 否；且本地镜像含 `OPENAI_BASE_URL` 补丁，换官方镜像会丢功能 |
| `vicoa` / `memos-plugin` / `orca-serve` | 未查到公开镜像 | 否 |

**结论**：10 个 `:local` 都是按本栈定制构建（端口、数据路径、补丁、多服务拆分），没有可直接等价替换的在线镜像；私有 GHCR 包还缺认证。按 `.rules/rules.md`「官方镜像做不到的先报用户」，`image:` 暂不改动，待用户定方案（提供私有 registry 地址 / 允许停机改造 / 停用服务 / 登记例外）。

#### jfs-ol 挂载整改（2026-11-05）

- 15 处文件类挂载已从 `/docker-data/<svc>/...` 改为 `/docker-data/jfs-ol/<svc>/...`（14 个 `stack.yml`）；数据库/凭证/配置类例外保持本地盘（`paperclip/config/pi-models.json` 等单文件配置挂载不改，FUSE 下会变成目录）。
- **仓库 yml 改动不会自动迁移节点数据**：部署前必须在目标节点把旧目录 `rsync` 到 jfs-ol，确认 `systemctl is-active juicefs-ol-mount` 后再 `nodes/stack.sh <svc> deploy <node>`。
- 工作区 38 个纯残留运行时目录（4.8G，全部未入库）已移至 `~/Code/docker_service_runtime_backup/`；被 compose `./data` 引用的 4 个目录（lobehub/rustfs/tailscale/orca）保留原位。

## 必读规则

- `.rules/rules.md` — Compose 配置规则、Cloudflare Tunnel、端口分配
- `skill://no-env-var-compose` — 禁止环境变量插值
- `skill://web-search-calling` — web_search 工具调用规范

## 文档原则

- 本文件和 `.rules/` 只放规则和指针，不复制源数据
- **单一数据源**：
  - Mac 域名路由 → `cloudflared/config.yml`（主 tunnel）
  - 远端节点路由 → `cloudflared/routing.yml`（edge tunnel，**同目录**）
  - 端口 → 各服务 `stack.yml` `ports:`
  - 凭证 → 各服务 `stack.override.yml`（不入库）
- 服务自有数据归各自目录（如 `buzz/MEMBERS.md`），不集中到 rules
- 按需加载：索引指向源文件，不内联全部内容

## 约定

- **术语「Swarm / Swarm 集群」（2026-10-23）**：对话与运维里特指 **Mac Mini 上管理的 Docker Swarm 集群**（本工作区 `Container/docker_service/`，相对仓库根；manager 入口在 Mac Mini/OrbStack，节点含 ubuntu / ubuntu-home 等）。不是泛指其它机器或其它环境的 Swarm。
- **每服务独立目录，唯一编排 = swarm 版 `stack.yml`（只接受 swarm，2026-10-13 起强制）**：compose 存量已全量清理（33 个服务的 `docker-compose.yml` 已删除，git history 可回滚）；新服务/新部署一律 `nodes/stack.sh <service> deploy [node]`，不再产出 compose
- **禁止自建镜像，只用官方镜像（2026-10-24 用户定规，强制）**：不得 `docker build`、不得写 Dockerfile、不得新增 `:local` 镜像；需求只能靠配置满足（env、command、bind 配置文件、官方 sidecar 组合）。官方镜像满足不了的先报用户。详见 `.rules/rules.md`「Swarm 镜像来源与拉取」
- 禁止 `${VAR}`、`env_file`、`.env` 依赖；真实凭证写入 gitignored 的 `stack.override.yml`（stack.sh 渲染时自动合并进栈），主 `stack.yml` 只留结构与非敏感配置（2026-10-08 起仓库公开，凭证一律不入库）
- `container_name` + `restart: unless-stopped` 必填；数据库必填 `healthcheck`
- 默认凭证：用户名 `admin`，密码不入库（本机 `.codem/memory/local.md`）
- 公网域名 `*.r9zbjcb.dpdns.org`，单一 `cloudflared/` swarm 栈双服务（2026-10-13 compose 全退役）：① `cloudflared` 主 tunnel 2 副本钉 ubuntu（Mac 域名路由真相源 `config.yml`）；② `cloudflared-edge` edge tunnel 1 副本（远端节点路由真相源 `routing.yml`，edge.sh 管理 init/sync/route/info）。变更流程：改 config.yml/routing.yml → 同步 ubuntu `/docker-data/cloudflared/` → `nodes/stack.sh cloudflared deploy ubuntu`（edge 改 routing.yml 则走 `cloudflared/edge.sh <node> sync`）
- 持久数据禁止 Docker 命名卷，bind mount 到服务自有目录（如 `./data:/app/data`），见 `.rules/rules.md`
- **编排文件单一本源（强制，2026-10-11 起；2026-10-13 收敛为 swarm-only）**：yml 只存在于当前仓库，禁止在任何节点上手写/新建/长期存放部署 yml。唯一定本源 = `<service>/stack.yml`（+ gitignored `stack.override.yml` 凭证层）。**变更闭环**：改仓库 `stack.yml` → 提交 → `nodes/stack.sh <service> deploy [ubuntu|orbstack]` → 远端容器重建生效；节点上直接 `docker compose`/改 yml 属违规操作，其改动不落库、下次分发即丢失。stack.sh 只把合并后的配置经 docker context 远程下发（产物落 mktemp、即用即删），**节点盘上不留 yml**——含凭证的渲染结果严禁重定向到节点文件
- **compose 白名单例外（2026-10-13 起，除此名单外不得新增/保留 compose）**：① `juicefs/`——仅 `docker-compose.mac.yml`（Mac 侧挂载/failover；元数据 redis 2026-10-13 已迁 swarm 栈 `juicefs_jfs-redis`，原 `docker-compose.yml` 已删）；FUSE 挂载本身在 systemd，swarm 无法承载（stack deploy 忽略 privileged/devices/security_opt，apparmor 挡 mount，论证见 `nodes/swarm.md`）；② `openlist/` `rustfs/` `tailscale/`——Mac 本地基建（本地镜像/宿主网络/TUN，swarm 约束不适用）；③ `lobehub/` `ngrok/` `openhands/` `orca/` `paseo/`——P3 停用存量 compose（stack.yml 已补齐的，恢复启用走 stack.sh 部署；stack.yml 部署后 compose 文件仅作回滚参考；paperclip 已于 2026-10-20 经 stack.sh 恢复启用并改 swarm-only，其 docker-compose.yml 待删）。`nodes/deploy-compose.sh` 仅为上述例外服务保留

> **白名单免责声明**：上述白名单服务因技术限制（FUSE 挂载/apparmor 约束、宿主网络/TUN 设备、systemd 管理 FUSE）暂不受「唯一编排 = swarm 版 stack.yml」约束，仍用 compose/systemd 运行。新服务若遇同类限制，需经评估确认无 swarm 替代方案后方可申请加入白名单。
- **节点上的 yml 只有两类合法存在，都不是漂移、勿清理**：① 上游源码自带的 vendor compose（`<service>/src/**`、`/docker-data/build/*-src/`，如 `octop/src/docker/docker-compose*.yml`、`opendots-src/compose.yml`）——是 `git pull` 产物，**禁止用于部署**，部署一律用仓库版；② 1Panel 自管（`/opt/1panel/apps/**`，非仓库范围，勿动）。漂移排查：`find /docker-data \( -name "docker-compose*.yml" -o -name "compose*.yml" -o -name "compose*.yaml" -o -name "stack.yml" \) 2>/dev/null`，命中的应只有上述两类（2026-10-11 baseline：7 个，全在 `opendots-src/`、`octop/src/docker/`、`openmuse-src/src/infra/` 源码树内）
- **ubuntu 节点数据标准（强制，2026-10-10 起）**：ubuntu-1 上部署/运行的服务，文件类数据卷（workspace/uploads/artifacts/生成物/归档等）一律 bind mount `/docker-data/jfs-ol/<service>/...`（JuiceFS→S3 阿里云盘，栈见 `juicefs/README.md`）；仅两类例外留本地 `/docker-data/<service>/`：① 数据库/高频热写（postgres/redis 等）② 凭证/密钥类（不上第三方网盘）。新服务 yml 按此标准写，不合规不合入；启动前 `systemctl is-active juicefs-ol-mount` 确认 FUSE 已挂

## 运维教训：公网 tunnel + 单副本 origin（2026-10-20）

**现象**：`https://9router.r9zbjcb.dpdns.org/...` 间歇 **503** 后自愈；本地 `127.0.0.1:20131` 与 `/api/health` 在恢复后正常。Dashboard `/dashboard/endpoint` 未登录时 **307→/login** 是产品行为，勿当故障。

**根因（已取证）**：对 `cloudflared`（ubuntu 副本）与 **唯一** `9router` 副本在同一窗口做 **stop-first** 滚动 → origin `:20131` 空窗约 **90s** → tunnel 日志 `Unable to reach the origin` / `EOF` → CF Edge **503**。不是 JuiceFS、OOM、节点 drain。ubuntu-home 上 cloudflared 仍在也救不了——mesh 无后端照样 503。

**硬规则**：

1. **禁止**同一操作里同时 rolling `cloudflared` + 其公网 origin（如 `9router`）。改 tunnel/`config.yml` 时：**先确认 origin 健康**，再逐副本停 cloudflared（另一节点副本顶着）；改 origin 时：**先别停** 还在服务该 hostname 的 tunnel 副本。
2. **`9router`（及同类单副本公网后端）**：`update_config.order` 用 **`start-first`**，缩小 ingress 空窗。
3. **`cloudflared`**：因 `max_replicas_per_node: 1`，**必须保持 `stop-first`**（`start-first` 会 Pending 挂死）；滚动只能接受短空窗，靠多节点副本错开。
4. 定期清僵尸：`docker ps -a --filter name=cloudflared`——Swarm 记 Failed 但容器仍 Up 的 connector 要 `stop/rm`，否则同节点双 connector。
5. 取证口径：边缘 503 先看 cloudflared「Unable to reach the origin」与两服务 task CreatedAt/Shutdown 是否同窗；业务上游（lingzhi）4xx/5xx 与边缘 503 分开查。

详情：会话笔记 `9router-503-20261020`（box `/workspace/plans/`）。

**同日追加 · CF 502 / Swarm task↔container 失同步（约 13:06–13:12 CST）**：

**现象**：公网 **502**（不是 503）；cloudflared 日志对 origin `:20131` **connection refused**；`/api/health` 边缘失败，隧道副本本身仍 Running。

**根因**：Swarm 将 `9router` task 标为 **Complete**，但同名孤儿容器仍 **Up/healthy**，且 **未再 publish 宿主 `:20131`**（task↔container 失同步）。ingress mesh / `host.docker.internal:20131` 无后端 → CF 502。常与镜像热补丁 tag（如 `patched-gpt6.1sol` / commit 风格层）或 `restart_policy: on-failure` 下进程 **exit 0**（Complete 后不补副本）同窗相关。

**修复口径**（勿只 scale；勿同时滚 cloudflared）：
1. `docker rm -f` 孤儿 9router 容器（`docker ps` 仍 Up 但 Ports 无 `20131`）
2. `docker service update --force --update-order start-first 9router_9router` 拉起新 task
3. 验证：`ss`/`curl 127.0.0.1:20131/api/health` + 公网 `https://9router.r9zbjcb.dpdns.org/api/health`

**检测**：`docker service ps` 见 Complete（Running=0）且 `docker ps` 仍有 9router Up、宿主无 `20131` → 即本故障。看门狗：`9router/watch-orphan.sh`（Mac cron 每分钟）。

**HA 结论（勿盲目 replicas≥2）**：`/app/data/db/data.sqlite` 为嵌入式单写者，两副本共卷会坏库；数据在 ubuntu 本地盘 `/docker-data/9router/data`，与 ubuntu-home 不共享。隧道侧 cloudflared 已 2/2 + Swarm ingress mesh。应用侧保持 **1 副本** + `update_config.order: start-first` + `restart_policy.condition: any`（避免 Complete 后副本归零）+ 孤儿看门狗。真多活需换 Postgres/分 DATA_DIR 的独立实例，另立迁移。

详情：会话笔记 `9router-ha-20261020`（box `/workspace/plans/`）。

## 存储分层注意事项（2026-09-29 核实）

- 提供方层是 S3/文件基石，**禁止把其数据迁到 `juicefs-fs`**（自举死环）：`openlist/`（S3 网关端口 5246，背靠阿里云盘 `/ali`；其 `data/` 64M 全为日志，`data.db` 仅 72K 自身元数据）、buzz-minio（juicefs 对象存储后端；Mac 实例 2026-10-13 随旧 juicefs 退役已停、数据保留）、`rustfs/`（S3 API 9010）
- **文件系统层**：`juicefs/` 是唯一 juicefs 线（三目录 2026-10-13 合并：旧 Mac juicefs-fs 栈同日退役，容器全停数据保留可回滚）。**当前磁盘上 `juicefs/` 目录存放 jfs-ol 相关配置（systemd unit、rebuild-dependents.sh、README.md），旧栈数据已归档/保留，不再运行 compose**。jfs-ol = ubuntu systemd 主挂载（服务端）+ Mac compose 挂载/failover（客户端）+ ubuntu-home systemd 后备挂载，共享同一 redis 6390 db1 + openlist u1 S3→阿里云盘。**挂载重启后必须重建全部 bind jfs-ol 的容器**（ENOTCONN，2026-10-13 18h 故障根因）——已由 `juicefs/rebuild-dependents.sh` 看门狗（Mac cron）自动完成，人工立即重建跑 `juicefs/rebuild-dependents.sh run`。~~**omniroute 自身数据禁止上 juicefs（循环依赖），`9router/` 同理~~——**2026-10-14 更正：该循环依赖前提已失效**——旧 juicefs-fs 栈的元数据后端是 omniroute-redis db2 + buzz-minio，故 omniroute/9router 不能上；**jfs-ol 后端是 redis 6390（swarm 栈 `juicefs_jfs-redis`）+ openlist u1 S3，与 omniroute/9router 无依赖关系**。现状：9router 数据在 jfs-ol `/docker-data/jfs-ol/9router-home/data`（2026-10-13 起正常服务中）；omniroute data/logs 按例外①留本地盘（sqlite + 请求日志高频热写，hermes 实踩热写上 jfs 读 91kB/s 拖垮 5000 次/h open-close，2026-10-13 已迁本地）；SQLite 上 FUSE 仅限单容器单写者的冷库
- DuckDB/JuiceFS 改造只针对消费方：文件卷候选 `multica/` uploads、`omnigent/` artifacts、openclaw/openhands/dario workspace；历史/分析表（omniroute usage_history、9router usageHistory）可 offload 为 parquet 上 S3
- **ubuntu 数据卷强制标准（2026-10-10 升格为全量规则，原 P3 试点 2026-10-09；2026-10-11 核实修订）**：ubuntu-1 上所有服务的文件类数据卷统一 bind mount `/docker-data/jfs-ol/<service>/...`（JuiceFS→S3 阿里云盘）；已切：octop（data 50M）、**hermes（2026-10-11 从 zerofs 切入 jfs-ol、2026-10-13 热写 sqlite/state 迁回本地盘，现仅 3.6G uv 冷缓存 bind 回 jfs-ol home 子目录）**、dario、openhands、paseo、youtu-agent、orca、bifrost、llm-mux、openbot（workspace/profiles）、paperclip（data/instance）、openclaw（workspace；config/auth-profile-secrets 留本地盘 `/docker-data/openclaw/`——凭证+state 热写例外，2026-10-10 起脱离 zerofs 栈）；例外及原因：① 数据库/高频热写留 ubuntu 本地（openbot/paperclip 的 postgres、memos 纯 sqlite、omniroute sqlite+请求日志、multica/cumora/omnigent/litellm postgres、hermes sqlite/state）、② 凭证不上第三方网盘（cliproxyapi auths、openclaw config/auth）、③ 存储栈自身不能上 jfs（openlist u1 是 jfs 的 S3 后端；~~jfs-redis-ubuntu 是 jfs 的元数据~~ **2026-10-13 起 jfs 元数据 redis 已迁 swarm 栈 `juicefs_jfs-redis`，数据落本地盘 `/docker-data/juicefs/redis`**）、④ 纯数据库栈无文件卷（buzz/lobehub/litellm）；P3 启动前确认 `systemctl is-active juicefs-ol-mount`（FUSE 未挂时 bind mount 会落到空目录）
- **jfs-ol 数据与性能语义（2026-10-11 核实）**：`/docker-data/jfs-ol` 现为 hermes/octop/openclaw 的**活数据**底座（非只读归档）；吞吐实测写 3.1 MB/s、读 0.16 MB/s（阿里云盘 API 瓶颈，读速异常慢于文档旧值 2.7MB/s，服务真上生产前需复测）——**hermes 属热写接入（sqlite/cron/gateway state）已迁本地盘**（afcdec5a，仅 uv 冷缓存留 jfs）；~~待清理：`9router/` 317M~~ **2026-10-14 已清理**：旧孤儿 `9router/`（317M，重命名 9router-home 前的旧数据）与 `omniroute/`（2.3G，Oct-10  cutover 未采用的迁移副本）、3 个测试散文件（_wbprobe.bin/poc-ubuntu.txt/t1.txt）共释放 ~3G；bifrost/dario/llm-mux/openbot/openhands/orca/paperclip/paseo/youtu-agent 下的 32K 空壳目录；**`/docker-data/zfs` 已无消费者**（hermes/openclaw 均切 jfs-ol），其下 hermes 1.3G + openclaw 6.5K + `*-test.txt`/`probe3.txt` 为切换前旧副本，确认无回滚需求后可随 zerofs 栈一并退役
- S3 后端选择：热数据走 buzz-minio / rustfs；冷归档可走 openlist S3 端点（网盘延迟/限流，不适合热查询，禁止做 juiceFS 对象存储后端——指 Mac 侧实例，因其数据走 22Mbit/s 慢链路；**ubuntu 侧 openlist u1 + jfs-ol（`juicefs/`）是唯一例外**：JuiceFS 元数据在本地 redis、无需条件写，实测可用）；zerofs 禁接 openlist（条件写死结，见 `zerofs/README.md`）；ubuntu 侧冷归档 2026-10-09 起走 openlist u1 实例直连网盘，不再绕行 Mac（22Mbit/s 瓶颈）
- 冷归档位置（2026-09-30 迁入；**2026-10-13 退役前实测 `/archive` 已不在旧 juicefs-fs 内**——fs 仅剩 `work-sym/qlib_data` 187.4M + 2 个测试文件，归档疑已被后续清理，真实去向待确认，勿再依赖此路径）：原记录 `juicefs-fs:/archive/` 下 `omniroute/db_backups`（17 个历史全量备份）、`ai-gateway/db`（bak/corrupt 副本）、`paperclip/postgres-data`、`litellm/postgres-data`——后两者是停用服务回滚数据，恢复时先从归档拷回本地再 up；另有 `uptime-kuma/kuma-data-20261008.tar.gz`（2026-10-08 服务删除前全量归档）

## 服务索引

AI 编排：`deepseek-harness/` `penguin-harness/` `paseo/`（非自启）`omnigent/`（公网 `omnigent.r9zbjcb.dpdns.org`，2026-09-18 已更新）
Agent 运行时：`openclaw/`（2026-10-11 swarm 化完成：`stack.yml` 部署 ubuntu，compose 容器退役；卷分类 workspace 上 jfs-ol、config/auth 留本地盘；两个实踩坑——① gateway 冷启动 >60s，healthcheck start_period 须 ≥240s 否则被 swarm 误杀（dockerexec: unhealthy container, exit 143）；② 容器 hostname 变化触发 state ownership 陈旧锁（GatewayLockError），修法=scale 0 后独立容器跑 `doctor --fix --force --non-interactive` 且带 env `OPENCLAW_SERVICE_REPAIR_POLICY=external`；③ gateway 收 SIGTERM 后 drain 预算 315s，swarm 默认 10s grace 强杀 → ownership 锁残留 90s fresh → 后续任务连环 GatewayLockError exit 1，已设 `stop_grace_period: 5m`；④ 启动后 rss 实测 773M 触发 critical 内存告警，1G 贴 OOM 线，已提 1.5G）`hermes/`（2026-10-09 已迁 ubuntu-1；2026-10-11 数据从 zerofs 切入 jfs-ol、**2026-10-13 sqlite/state 热写迁回本地盘 `/docker-data/hermes/data`，仅 3.6G uv 冷缓存留在 jfs-ol `/docker-data/jfs-ol/hermes/data/home`**（热写上 jfs 读 91kB/s 致 5000 次/h open-close，afcdec5a）；swarm 部署）`orca/`（停用，非自启）`openbot/`（disabled profile，未运行）`openhands/`（已停用）
LLM 路由：`ai-gateway/`（1Panel AI 网关，聚合入口，端口 4001，公网 `ai.r9zbjcb.dpdns.org`，上游远端 9router；embeddings 直连 9router——远端机器离线中暂 401，待 9router 面板重发 key，见其 README 故障记录 2026-10-11）`omniroute/`（本地 LLM 路由，dashboard 20128 / API 20129，公网 `omniroute.r9zbjcb.dpdns.org`；gateway 已接入——chat 账号（omniroute-chat 组）正常，embeddings 账号因 openrouter 无余额 402 / 9r provider 验证模型误配 403 暂不可用，2026-09-29 核实）`litellm/`（**已移除 2026-10-25，安全问题多次，用户拍板**——目录、ubuntu 数据 `/docker-data/litellm`+`/docker-data/jfs-ol/litellm` 全删，git history 可回滚）`9router/`（9Router 面板/公网入口，**swarm 栈钉 ubuntu-1 常驻**、服务名 `9router`，端口 20131，连 `9router.com` cloud 同步；2026-10-11 起公网 `9router.r9zbjcb.dpdns.org` 由它承接——原远端机器 HA 隧道 `9f04d22f-…` 离线致 502，已切 swarm 隧道→20131，详见 `ai-gateway/README.md` 故障记录）
本地引擎（2026-09-29 部署，仅环回 127.0.0.1）：`cliproxyapi/`（CLIProxyAPI 订阅转 API，8317 + OAuth 回调 8085/1455/54545/51121/11451，管理面板 `http://127.0.0.1:8317/management.html`）`llm-mux/`（Mux，CLIProxyAPI refactor，8319）`bifrost/`（maximhq/bifrost AI 聚合网关，Web UI 8080；注意与同名网络代理工具 Bifrost 是两个项目）`dario/`（dario-code 开源 Claude Code 克隆 CLI，无端口，`docker exec -it dario dario`）`laya-server/`（LAYA 结构化决策模型自托管 API+Web UI，1Panel-dev，2026-10-15 部署：swarm 栈钉 ubuntu v0.1.2，端口 8308，镜像内置 multilingual 模型；SQLite 单文件例外留本地盘 `/docker-data/laya-server`，仅 Tailscale 不上公网）
编码代理：`paperclip/`（2026-10-20 恢复启用：swarm 栈钉 ubuntu-1，镜像 ghcr.io/paperclipai/paperclip:latest（经 ghcr.nju.edu.cn 拉取，1ms.run 对该 repo 卡死）；公网 `paperclip.r9zbjcb.dpdns.org` 经主 tunnel → mesh 30002；DB=外接 paperclip_postgres（svcnet 内，本地盘 `/docker-data/paperclip/postgres-data`，空库新起）；data/instance 上 jfs-ol。**新版 config schema 必填 `$meta`/`database`/`logging`/`server`**，运行时 config.json 在 jfs `/docker-data/jfs-ol/paperclip/instance/config.json`（勿 :ro 单文件挂载——entrypoint `chown -R /paperclip` 撞 ro 文件系统 exit 1 实踩）；DB 主机名必须用全局服务名 `paperclip_postgres`——svcnet 共享 overlay 里短名 `postgres` 解析到 4 个不同栈的 PG（实踩 28P01）；init 4-5min，healthcheck start_period 300s；内存 512M→1536M + NODE_OPTIONS=768M（512M 下 server 启动即 JS heap OOM 实踩））`octop/`（2026-10-09 迁 ubuntu-1，本地构建镜像；S3 存储后端=openlist u1 S3 网关 5246 bucket `octop`→阿里云盘，2026-10-11，site-packages 补丁见 `octop/patch-deps.sh`）`youtu-agent/`（swarm 钉 ubuntu；**2026-10-15 公网经 shared-nginx Basic Auth** `youtu.r9zbjcb.dpdns.org`→`:8313`，本体仅 svcnet）
记忆/知识库：`tencentdb-agent-memory/` `buzz/`（P3，2026-10-11 已恢复：swarm 栈钉 ubuntu，relay 8311 + postgres/redis/minio，数据 `/docker-data/buzz/`，公网 `buzz.r9zbjcb.dpdns.org` 200；Mac buzz-minio 2026-10-13 已停（旧 juicefs 退役后无消费者，数据保留），与 ubuntu 栈自带 minio 无关互不依赖） `memos-plugin/`（MemOS local-plugin，记忆+技能自进化，公网 `memos-plugin.r9zbjcb.dpdns.org`，密码锁；LLM 走 ai-gateway；双向同步 openviking 与 tdai，cron 每 10 分钟）`qwenpaw/`（P3，QwenPaw 个人 AI 助手 agentscope-ai/QwenPaw，2026-10-15 接入：swarm 钉 ubuntu，Console 8323，公网 `qwenpaw.r9zbjcb.dpdns.org`，鉴权 admin/见 override；镜像经 ACR 中国区源拉取——Docker Hub 直连超时，ubuntu daemon.json 已补 registry-mirrors）
应用平台：`lobehub/`（P3，默认 ubuntu swarm 常驻） `multica/`（2026-09-18 镜像已更新）`openviking/` `openlist/`（Mac 主实例，2026-10-10 撤公网仅内网/Tailscale 访问；2026-10-09 新增 ubuntu-1 第二实例，作 ubuntu 侧冷归档 S3，web 5244 / S3 5246，仅 Tailscale 不上公网） `cumora/`（agent 团队聊天，postgres+redis+本地镜像 server，端口 8399，公网 `cumora.r9zbjcb.dpdns.org`）`nanomuse/`（nanoMuse 自建中继 + 网页版运行时，2026-10-08 部署：relay 源码本地构建，端口 8314，公网 `nanomuse.r9zbjcb.dpdns.org`，上游 ai-gateway（deepseek-v4.1-flash），验证码打日志；app 运行时仅环回 `127.0.0.1:8315`；源码浅克隆在 `nanomuse/src/`（不入库），更新：`cd src && git pull && docker compose up -d --build`）
AI 网关：`freellmapi/`（FreeLLMAPI，34 免费 LLM provider 聚合为 OpenAI 兼容端点，2026-10-18 接入：swarm 部署 ubuntu-home（用户指定；`stack.yml` 无 placement，约束由 stack.sh 注入），端口 3001，数据 SQLite 本地盘 `/docker-data/freellmapi`，仅 Tailscale 不上公网（Mac 本机 127.0.0.1 不可达——mesh 坏已知问题）；镜像走 ghcr.nju.edu.cn 镜像源；ENCRYPTION_KEY 在 stack.override.yml）
`magpie/`（yetone/Magpie LLM 网关+Web UI，2026-10-19 接入：swarm 部署 ubuntu-home（`stack.yml` 无 placement，约束由 stack.sh 注入），端口 gateway 3425 / web 3430，数据本地盘 `/docker-data/magpie/config`（凭证例外②不上 jfs-ol，uid 65532），仅 Tailscale 不上公网；镜像 `ghcr.nju.edu.cn/yetone/magpie:latest`（ghcr.io 直连 RST）；`MAGPIE_WEB_KEY`/`MAGPIE_PUBLIC_URL=http://100.115.222.17:3425` 在 stack.override.yml；周更见 `magpie/README-upgrade.md`（ubuntu-home cron 周一 04:00））
连接器网关：`open-connector/`（OpenConnector，1400+ SaaS 连接器，OAuth 凭据托管，MCP/HTTP/CLI 接入；双部署——**CF Workers `connector-cf.r9zbjcb.dpdns.org` 为主**，Docker 本地 8398 `connector.r9zbjcb.dpdns.org` 为热备，**token 共用仅用于鉴权，连接/OAuth 数据面各自独立存储（CF Workers 用 KV/D1，Docker 用本地 DB）**，详见 `open-connector/README.md`）
基础设施：`rustfs/`（RustFS S3 对象存储，S3 API 9010 / Console 9011，镜像 rustfs:local 本地构建，work-sym 数据湖专用，见其 README）`cloudflared/`（公网入口，2026-10-13 原 cloudflared-edge/ 合入本目录且 compose 全退役、单栈双服务：① Mac 域名走 `cloudflared` 主 tunnel（swarm 2 副本钉 ubuntu，真相源 config.yml）；② 远端节点走 `cloudflared-edge` edge tunnel（swarm 1 副本，每节点一条 named tunnel `<node>-ingress`，声明源 routing.yml，edge.sh 管理 init/sync/route/info，init 自动布署栈）；节点标准路径 `/docker-data/cloudflared/`（config-edge.yml 渲染产物 + credentials-edge.json 凭证本地盘例外）；已接入 ubuntu-1：octop/openclaw/hermes 直连对外，实测 200）`dpanel/` `dockge/`（Dockge compose 栈管理面板，端口 8321，公网 `dockge.r9zbjcb.dpdns.org`，栈目录挂载 `Container/docker_service/`（项目相对路径，宿主绝对路径由部署环境解析），s3-data 用空目录遮罩防 NFS 卡死，因 Docker 地址池耗尽用 `network_mode: bridge`）`gotify/` `tailscale/` `tailcat/`（tailcat，WireGuard 数据面隧道，无控制面，exit-node 模式，非公网）`ngrok/`（未运行）`shared/nginx/` `openlist/` `bitwarden/`（Vaultwarden，端口 8305，公网 `bitwarden.r9zbjcb.dpdns.org`，2026-09-30 已启动，数据在 jfs-ol `/docker-data/jfs-ol/bitwarden`，2026-10-10 自 juicefs-fs 冷迁，**已有 `stack.yml`，swarm 部署 ubuntu 常驻**）`juicefs/`（**jfs-ol 唯一配置目录**，2026-10-13 由 juicefs-ubuntu + juicefs-mac 合并：ubuntu systemd 主挂载（服务端，redis 6390 + openlist u1 S3）+ Mac `docker-compose.mac.yml` 挂载/failover 兜底（P0 漂移前才拉起）+ ubuntu-home 后备挂载；详见 `juicefs/README.md`）
代理：`proxy/`（sing-box/mihomo/nginx 订阅三合一，容器已停）`sing-box/`（备用 sing-box 配置，无 compose）`headroom/`（上下文压缩代理，headroomlabs-ai v0.39.1+，镜像走 ghcr.milu.moe；**2026-10-15 撤 ingress，仅 svcnet overlay**，9router 经 `http://headroom:8787`；上游真源 github.com/headroomlabs-ai/headroom）
非 Compose：`qm/`（npm 部署）`scripts/`（维护脚本）
量化交易：`joinquant-qmt/`（非 Compose，聚宽策略 + QMT 实盘 + 飞书表格信号，见其 README.md）

详情查各目录 `stack.yml` 和 `README.md`。

## 运行位置现状（2026-10-09）

**Mac mini（控制+公网入口+存储节点）当前在跑：**

- P0–P2 全部：`cloudflared/`（Mac 侧公网域名入口，ubuntu 三服务除外）`ai-gateway/`；`openviking/` `tencentdb-agent-memory/` `memos-plugin/` `openlist/`；`deepseek-harness/` `multica/` `nanomuse/` `tailcat/`
  - **2026-10-14 核实：omniroute 已不在 Mac**——2026-10-10 swarm 化后钉 ubuntu-1 常驻（omniroute_omniroute + omniroute_redis 均在 ubuntu），Mac 侧仅余 openlist（compose 白名单）在跑；旧 Mac compose 容器（Created 未启动）已清
  - 已退役（2026-10-13，旧 juicefs 收敛）：`juicefs/` 含 buzz-minio 后端已全停（零活跃消费者），数据保留；buzz-minio 的 ubuntu 侧 swarm 实例不受影响
- 未标记存量·**已迁 ubuntu-1（2026-10-09）**：`openclaw/`（公网经 edge tunnel 直接对外；config/auth-profile-secrets 留本地盘，workspace 上 jfs-ol）`hermes/`（同上；记忆网关仍指 Mac 100.110.114.21:8420）——数据全新（用户拍板抛弃 Mac 历史），2026-10-11 前挂 `/docker-data/zfs`（zerofs 栈）、**2026-10-11 已切 jfs-ol `/docker-data/jfs-ol/hermes/data`**（实测切库无数据丢失）、**2026-10-13 热写迁本地盘**（afcdec5a，同 Agent 运行时段）；Mac 侧容器已 down，数据目录保留可回滚
- 未标记存量·**待迁 ubuntu**：`gotify/` `dpanel/` `dockge/`（dpanel/dockge 迁后改管 ubuntu 本机 Docker）`penguin-harness/` `omnigent/` `cumora/`
- 未标记存量·**评估后留 Mac**：`tailscale/` `shared/nginx/`（组网/反代基石）`rustfs/`（Mac S3 基石，不迁；**2026-10-14 核实组合规编排=compose（白名单②），容器当前已停、数据保留**——曾出现 untracked stack.yml 与 compose 双编排漂移，已删 stack.yml 收敛回 compose）`headroom/`（9router 链路件；9router 本体 2026-10-11 起已 swarm 钉 ubuntu-1，见上方 LLM 路由）`open-connector/`（Docker 热备，主体在 CF Workers）`qm/` `joinquant-qmt/`（非 Compose）
- openclaw 2026-10-09 修复 crash loop（openclaw.json 曾截断 10345→2340 字节致 gateway 段丢失，`doctor --fix --generate-gateway-token` + `gateway.mode local`），备份在 `openclaw/config/openclaw.json.bak*`；**2026-10-11 纠错：公网返回 403 不等于「token 鉴权正常」**——曾因这句误判放过一次真实故障。403 必须看 body：`proxy_attribution_required` = 缺 `gateway.trustedProxies`（域名根本打不开），缺 token 才是鉴权问题。修复详见 `openclaw/README.md`

**ubuntu 算力节点（100.113.73.61，SSH zhangliu@）当前在跑：**

- 仓库部署：`cloudflared/` edge tunnel（2026-10-10 建、2026-10-13 合入 cloudflared/ 单目录；ubuntu-1 公网入口，tunnel `ubuntu-1-ingress`，容器名 `cloudflared-edge`、路径 `/docker-data/cloudflared/`（config-edge.yml + credentials-edge.json，凭证本地盘例外不入 jfs）；变更：改 `cloudflared/routing.yml` → `cloudflared/edge.sh ubuntu-1 sync`；新节点：`nodes/nodes.sh` 登记 → `edge.sh <node> init`）`memos/`（**未部署存档**：stack.yml 就绪未 deploy，纯 sqlite 单文件数据库例外留本地盘 `/docker-data/memos`，恢复用 `nodes/stack.sh memos deploy ubuntu`）`openclaw/` `hermes/`（2026-10-09 迁入；2026-10-11 数据切 jfs-ol，见「jfs-ol 数据与性能语义」）`octop/`（同日迁入，本地构建镜像；S3 存储后端=openlist u1 S3 网关 5246 bucket `octop`→阿里云盘）；`openlist/` u1 第二实例（2026-10-09，冷归档 S3，网盘挂载须 web UI 重新授权）；`9router/`（swarm 栈钉 ubuntu-1，端口 20131，公网入口）；`qwenpaw/`（2026-10-15 接入：swarm 钉 ubuntu，Console 8323，公网 `qwenpaw.r9zbjcb.dpdns.org`，数据 jfs-ol `/docker-data/jfs-ol/qwenpaw/`、secrets 本地盘 `/docker-data/qwenpaw/secrets`）`laya-server/`（2026-10-15 部署，swarm 栈钉 ubuntu-1，端口 8308，数据 `/docker-data/laya-server` 本地盘）；存储栈 `zerofs/`（**2026-10-11 已无消费者**——原消费者 hermes/openclaw 均已切 jfs-ol；SeaweedFS S3 9110 + 宿主 ZeroFS FUSE 挂 `/docker-data/zfs`，全 systemd 非 Docker，可退役；其「接 openlist 实测不可行」结论见 `zerofs/README.md`，勿再试）；`juicefs/`（jfs-ol，2026-10-09 部署并接通网盘：JuiceFS 1.4.1 on openlist u1 S3 网关，FUSE 挂载 `/docker-data/jfs-ol`，systemd `juicefs-ol-mount`，数据落阿里云盘 `/ali/jfs-ol`，验证全通过，见 `juicefs/README.md`——适合冷数据/归档，hermes 热写已迁本地（afcdec5a）、仅 uv 冷缓存 bind 回 jfs；**元数据 redis 2026-10-20 起为 sentinel HA 拓扑（fixjfs 会话 2026-10-17 搭建、配置错误致 3 天写故障，本日修复）**：master=`juicefs_jfs-redis`(6390, ubuntu-1, AOF `/docker-data/juicefs/redis`)，replica=`jfs-replica-ubuntu`(6391@ubuntu-1, 无发布端口)+`jfs-replica-home`(6391@ubuntu-home)，哨兵 `jfs-sentinel`/`jfs-sentinel2`/`jfs-sentinel-home`(announce 26379×2+26380, quorum 2, monitor 100.113.73.61:6390)；**两节点挂载 unit 均走 sentinel URL**（`redis://:pass@jfs-master,host:26379,.../1`+env SENTINEL_PASSWORD），**禁止直连 redis://127.0.0.1:6390/1——failover 后 6390 沦为只读 slave，全部 jfs 写 IO error（10-17~20 实踩）**；down-after 5s 较激进，cloudflared/tunnel 等会滚动重建 6390 的操作会触发 failover，重建后须核实 6390 角色（`redis-cli info replication`）非 slave，slave 则 `replicaof no one` 拉回。恢复工具链在 ubuntu-1 `/home/zhangliu/fixjfs/`（wrapper.sh=挂载入口+probe 日志）；同日另发现 Mac 本机 DNS 192.168.100.1 超时（服务未受影响，跨机验证走 ubuntu-home））；**2026-10-13 swarm 化尝试结论：暂不可行**——stack deploy 忽略 privileged/devices/security_opt，docker-default apparmor 挡 mount 系统调用，swarm 服务逃不出 confinement，挂载留 systemd；同日部署**挂载重建看门狗** `juicefs/rebuild-dependents.sh`（Mac cron 每分钟，mount ID 变化即自动 `--no-resolve-image` 重建全部 bind jfs-ol 的 swarm 服务），「重挂→ENOTCONN→18h 故障」模式已闭环）
- **jfs-ol 健康基线（2026-10-14 复核）**：`juicefs-ol-mount` systemd active、`juicefs status redis://127.0.0.1:6390/1` 正常；占用 25G（2026-10-14 清理孤儿后，原 28G）；元数据 redis 已 swarm 化（`juicefs_jfs-redis` healthy）；容器内写 8MB → 读回 md5 一致、吞吐 2.8–3.3MB/s（= 阿里云盘 API 瓶颈，非本机链路）；数据 AES-256-GCM 加密落网盘。另注：**ubuntu-home manager 2026-10-14 核实 Down/Unreachable**——3 manager 现存 2（ubuntu-1 + orbstack），raft 仍有多数派不致命，但已无冗余，恢复前勿再动 manager 拓扑
- **待处理隐患（2026-10-11 核实，按严重度）**：① `openclaw-gateway` 内存压力——rss 669MiB vs 内部阈值 512MiB（128.7%）、`eventLoopUtilization=0.997`、`eventLoopDelayP99Ms=5356`、degraded 持续数百秒；healthcheck 仍 healthy、restarts=0、无 OOM，但贴着 1G limit 跑。**2026-10-11 实测重启无效**：restart 后内存 136MiB 起，60 秒内即爬回 654MiB、再次报 pressure；持续观察 5 分钟呈缓慢上升（18:55 624MiB → 19:00 698MiB），**已超重启前水位**——是基线工作集（sqlite worker ×N + session/state read worker）本就 ~630–700MiB 且仍在涨，非单纯泄漏；贴着 1GiB cap 有 OOM-kill 风险（至今 restarts=0）。根治要么提 `memory` limit 与 `NODE_OPTIONS=--max-old-space-size`（当前 1G/640M），要么降 worker 数；`restart` 只是分钟级 Band-Aid；排查用 `openclaw gateway diagnostics export`；② `openclaw/workspace` 上 jfs 但仅 15K（真正 66M state 在本地 config），且有 Oct-10 03:00 遗留的 `.fs-safe-*.tmp` 未清；③ 从 Mac 经 ssh notty 推来的 rsync 曾占用 jfs-ol 带宽写 `archive/`（33 分钟传 3.77GB），链路仅 2.7MB/s，大归档同步会拖慢其它服务写 jfs；④ `juicefs/README.md` 坑区补充：阿里云盘 `openFile/create` 偶发 `context deadline exceeded`（单次重试成功，属链路抖动）
- 1Panel 生产栈（非仓库管理，勿动）：redroid 云手机阵、skillhub、test_platform、appium/playwright、workgw/devicehub、mosquitto 等 ~75 容器；2026-10-10 核实更正：9router blue-green（20128）/headroom（8787）/cloudflared-ha-a 跑在远端 9Router 机器（另一台），**不在 ubuntu-1**——本节点只有 cloudflared-ha-b（token 模式，HA 隧道 `9f04d22f-…`——2026-10-11 起 `9router` 域名 DNS 已切 swarm 隧道，ha-b 不再承接其流量）
- 与仓库冲突的 1Panel 副本已卸载 8 个（bitwarden/gotify/dockge/openclaw/octop/deepseek-harness/ai-gateway/hermes-agent）+ omniroute 残留 yml；数据目录保留在 `/opt/1panel/apps/<app>/`
- 数据根约定：`/docker-data/<service>`（1777），yml bind mount 写绝对路径，一份 yml 跨节点；启动前查 1Panel 已占端口与 9000/9334

## 服务优先级

> **部署位置（2026-10-10 更新，取代 2026-10-09 定案）**：服务默认跑 ubuntu 算力节点；**仅 P0 允许落 Mac mini**（兜底位——ubuntu 故障时 P0 迁 Mac，其余服务不迁）；后续新节点陆续加入。**Docker Swarm 已启用（2026-10-10，推翻此前否决；2026-10-13 补 3 manager）**：ubuntu-1 = manager（Leader）+ ubuntu-home + Mac mini（orbstack）均为 manager，容忍 1 台 manager 故障不失 Raft 多数派；Mac 仍是兜底位（漂移优先级最低，仅保 P0），新节点接入 checklist 与坑见 `nodes/swarm.md`；存量 compose 服务已全量 swarm 化（2026-10-10 维护窗口：`<service>/stack.yml` + `nodes/stack.sh <svc> deploy ubuntu`，约束钉 ubuntu；P0 漂移演练闭环，见 `nodes/swarm.md`）
>
> **公网域名规则（2026-10-10 起拆分双隧道；2026-10-13 两目录合并为单一 `cloudflared/`）**：`*.r9zbjcb.dpdns.org` 分两条入口——① 远端节点（ubuntu-1 及后续新机器）由 `cloudflared/edge.sh` 在节点本机直接对外（每节点一条 named tunnel `<node>-ingress`，外网→CF→节点本机，不绕 Mac、不依赖 Tailscale，不受 Mac 22Mbit/s 上行限制；路由真相源 `cloudflared/routing.yml`，节点注册表 `nodes/nodes.sh`）；② 其余域名走 swarm `cloudflared` 栈（2 副本钉 ubuntu；真相源 `cloudflared/config.yml`，同步 ubuntu `/docker-data/cloudflared/` 后 `service update --force` 生效）。**新节点接入零目录复制**：`nodes/nodes.sh` 登记 → `cloudflared/edge.sh <node> init` → routing.yml 填 ingress → `edge.sh <node> sync` → `edge.sh <node> route <域名>` → curl 验证。ubuntu 侧 1Panel 的两个 cloudflared（token 模式）原服务 `9router.r9zbjcb.dpdns.org`（HA 隧道 `9f04d22f-…`），2026-10-11 起该域名 DNS 已切 swarm 隧道不再承接其流量，容器仍勿动。

> **记忆/技能主力原则**：`openviking/` `tencentdb-agent-memory/` `memos-plugin/` 遵循「要么不上、上了就是主力」：不随意停、不随意重构或替换、不随意迁移。记忆/技能数据有状态、丢失难恢复，任何停机或调整须先经用户确认。引入新的记忆/技能系统同样遵循此原则——要么不上，要么按主力标准对待，不做「试装看看」式的临时部署。

### P0 高优先（核心基础设施，不可停）

> 分类标准：基础设施，全栈依赖，不可停

- `cloudflared`（swarm 栈 `cloudflared`，下含两服务：`cloudflared` 主 tunnel + `cloudflared-edge` edge tunnel）— 2 副本钉 ubuntu，全部 Mac 域名公网入口；变更流程见 `.rules/rules.md`（主 tunnel：config 同步 ubuntu + force 滚动；edge tunnel：routing.yml → edge.sh sync + force 滚动）；Mac compose 双副本（a/b）已退役（2026-10-10）
- `omniroute/` — LLM 路由
- `ai-gateway/` — 聚合入口，公网 `ai.r9zbjcb.dpdns.org` → `host.docker.internal:4001`，上游为远端 9router（另一台机器）；消费方 key 见其控制台

### P1 中优先（应用平台，按需维护）

> 分类标准：能力共享，多服务复用

- `openviking/` `tencentdb-agent-memory/` `memos-plugin/` — 记忆/技能系统，见上方「记忆/技能主力原则」，不受 P1 按需停机惯例约束
- `openlist/` — 文件列表/网盘服务，2026-10-10 撤公网，仅内网/Tailscale 访问（web 5244 / S3 网关 5246；作存储后端不需公网 Web UI）
- `juicefs/` — jfs-ol 唯一 juicefs 线（2026-10-13 三目录合一；旧 Mac juicefs-fs 栈已退役存档）：ubuntu systemd 主挂载（服务端）+ Mac compose 挂载/failover（P0 漂移前拉起）+ ubuntu-home 后备挂载，停后端仅致不可用不丢数据。**2026-10-13 swarm 化结论：FUSE 挂载进不了 swarm**（stack deploy 忽略 privileged/devices/security_opt，apparmor 挡 mount），留 systemd；挂载重启由 `rebuild-dependents.sh` 看门狗自动重建 29 个依赖服务（详见 `juicefs/README.md`）

### P2 低优先（可随时停）

> 分类标准：多端跨主机跨平台，独立可停

- `deepseek-harness/`
- `multica/`
- `tailcat/` — WireGuard 数据面隧道（无 Tailscale 控制面），exit-node 模式，按需开
- `nanomuse/` — 自建中继 + 网页版运行时（2026-10-08），公网 `nanomuse.r9zbjcb.dpdns.org`；数据在 `nanomuse/data/`（cloud.db 与 CLOUD_SECRET 一起备份，勿轮换密钥）

### P3 默认 ubuntu 常驻（降级归档类，有 stack 即跑）

> 分类标准：非核心/可降级；**无额外指令时默认在 ubuntu 常驻运行**（不是「不 up / 默认停机」）。有 `stack.yml` → `nodes/stack.sh <service> deploy ubuntu`；仅明确停用、无 stack、或条目写明按需启停的才不拉起。

> 默认部署：`nodes/stack.sh <service> deploy ubuntu`；停用时 `docker stack rm <service>`；无 stack 的例外才用 `nodes/deploy-compose.sh`

- `buzz/`（swarm 钉 ubuntu）`lobehub/`（2026-09-19 从 P2 降级；默认 `stack.sh lobehub deploy ubuntu` 常驻）`qwenpaw/`（2026-10-15 接入，swarm 钉 ubuntu，公网 `qwenpaw.r9zbjcb.dpdns.org`）
- `paperclip/` `youtu-agent/` `openbot/`（disabled profile，amd64 镜像 QEMU 模拟）
- `orca/`（非自启）`openhands/`（已停用）`paseo/`（非自启）
- `ngrok/`（未运行）
- `proxy/`（sing-box/mihomo 已停，nginx 订阅在跑）
- `cliproxyapi/` `llm-mux/` `bifrost/` `dario/` — 本地 LLM 引擎/聚合（2026-09-29，归入 P3 按需启停）；按需部署 ubuntu 节点（有 `stack.yml` 用 `nodes/stack.sh <service> deploy ubuntu`，数据落 `/docker-data/<service>`）；访问从 Mac 走 Tailscale `100.113.73.61:<port>`；启动前先查 1Panel 已占端口与 9000/9334
- `laya-server/` — LAYA 结构化决策模型 API+Web UI（2026-10-15 部署，swarm 钉 ubuntu，端口 8308）
- `9router/` — **P3 分类但已常驻 ubuntu-1 swarm**（swarm 栈钉 ubuntu-1，端口 20131，公网入口 `9router.r9zbjcb.dpdns.org`），不再按需启停

**资源策略**：内存不够等资源紧张时，优先停止 P3（已停则顺延 P2）释放资源，不动 P0。

## 文档语言

中文优先。技术术语、路径、命令保留英文。

## 新服务部署选型（2026-09-08 起）

- 新增服务先评估是否适合 Cloudflare Workers（无状态 HTTP/SSR/API、静态站、D1/KV/R2 存储、Workers AI）；适合优先上 Workers，不再占本地 Docker
- 已上 Workers：`open-connector`（connector-cf 副本，见 `open-connector/README.md`）、`cloudflare-os`（本地已删除 2026-09-30）
- 不适合 Workers（本地 Docker 保留）：带容器沙盒/长驻进程/多服务编排的应用（如 `qm` 只有 fly/aws/docker target，无 cloudflare）
- Workers 部署通用注意：workers.dev 本机被墙，部署后需 Dashboard 绑自有域名；Cloudflare CLI 用官方 `cf`（`npm i -g cf`，2026-10-10 起，wrangler 已卸载；已 OAuth 登录，zone DNS 读写经 cf 可用，不再必须走 Dashboard；项目内 wrangler 配置如 open-connector cf-workers-src 用 `bunx wrangler` 按需拉包）；GitHub 直连不稳，clone/tarball 走 `https://gh-proxy.com/`
