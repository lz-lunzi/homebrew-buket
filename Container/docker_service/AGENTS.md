# Docker Service 工作区

部署编排方案仓库（相对仓库根 `Container/docker_service/`）。**本文件只放索引与规则**；配置细则、事故复盘、逐服务清单、历史快照一律不内联，按下方索引到源文件查看。

## 索引（唯一数据源）

| 想查什么 | 去哪看 |
|---|---|
| Compose/Swarm 配置规范、**白名单例外**、端口分配、镜像加速、CF CLI 政策 | `.rules/rules.md` |
| Swarm 集群 / 节点接入 / 漂移演练 / manager 拓扑 | `nodes/swarm.md` |
| JuiceFS jfs-ol 挂载、failover、依赖重建 | `juicefs/README.md` |
| 主/edge 隧道路由真相源 | `cloudflared/config.yml`、`cloudflared/routing.yml` |
| 端口 | 各服务 `stack.yml` 的 `ports:` |
| 凭证 | 各服务 `stack.override.yml`（gitignored，不入库） |
| 单个服务的部署状态、踩坑、升级方式 | 各服务 `README.md` |
| 事故复盘、历史运行位置快照、2026-11-05 整改过程 | `docs/AGENTS-archive-20261105.md`（**历史归档，不作当前依据**） |

## 文档原则

- 本文件与 `.rules/` 只放规则与指针，不复制源数据、不内联服务清单/复盘。
- 路径一律用项目相对路径（相对仓库根，如 `cumora/stack.yml`），禁止写死 `/Users/...`；宿主绝对路径由部署脚本 / 运行时解析。
- 中文优先，术语、路径、命令保留原文。

## 黑名单（禁止项，强制）

| # | 禁止 | 说明 |
|---|---|---|
| 1 | 上游源码树/构建产物入库（`src/`、`*-src/`、`src-repo/`、`*-repo/`、`node_modules/`、`dist/`、`build/`、`Dockerfile*`） | 源码在工作区外独立 checkout；仓库里最多在 README 记一句补丁与对应镜像 tag |
| 2 | 本地构建：`docker build`、`build:` 段、`Dockerfile`、构建脚本/步骤 | 2026-10-24 定规，见 `.rules/rules.md`「Swarm 镜像来源与拉取」 |
| 3 | `:local` / 裸短名 / 无 tag 镜像、`docker save \| load` 跨节点中转 | 只用在线镜像，写全 `registry/repo:tag` 并固定 tag；在哪跑就在哪 pull |
| 4 | 运行时数据入库（`data/`、`*-data/`、`logs/`、`cache/`、DB 文件、模型/会话缓存） | 仅作 bind mount 目标，保持 gitignored |
| 5 | `${VAR}`、`env_file`、`.env` 依赖；凭证写入主 `stack.yml` | 凭证只进 gitignored `stack.override.yml`，stack.sh 渲染时合并 |
| 6 | Docker 命名卷 | 持久数据一律 bind mount |
| 7 | 新增/保留 compose（白名单外） | 唯一编排 = swarm 版 `stack.yml` |
| 8 | 节点上手写 / 新建 / 长期存放部署 yml | 唯一定本源 = 仓库 `<service>/stack.yml`；stack.sh 下发产物落 mktemp、即用即删 |
| 9 | 文件类数据卷留在本地盘（白名单例外外） | 一律 bind `/docker-data/jfs-ol/<service>/...`；部署前确认 `systemctl is-active juicefs-ol-mount` |
| 10 | 同一操作里同时 rolling `cloudflared` + 其公网 origin | 复盘见归档；单副本公网后端用 `start-first`，cloudflared 保持 `stop-first` |
| 11 | 未经用户确认停/迁/重构记忆技能系统 | 见白名单「主力原则」 |
| 12 | 服务目录就地堆积 `*.bak*` 备份 | 改配置前不另存快照（历史靠 git）；确需临时快照一律放工作区外统一归档、定期清理，禁止散落堆积成噪音 |
| 13 | 正式配置的示例副本 / `.example` 模板文件入库（`*.example.*`、`*.example`、`*settings.example.*`） | **正式配置是唯一事实源**：gitignored 的 `stack.override.yml` / `.env` / `config.yaml` / `searxng-settings.yml` 等即定本，禁止再复制一份改名 `example` 入库（全量拷贝会与正式配置重复、夹带上游示例弱值、且零引用成噪音）。需说明有哪些字段时写进该服务 `README.md`，不另起示例文件 |

> 违反 1–4 的存量（无**官方**在线镜像的服务，清单见 `.rules/rules.md`「Swarm 镜像来源与拉取」、`orca` 的 `build:` 段）**不得新增**；**只认上游官方镜像**，第三方/社区重打包镜像一律不用（2026-11-05 用户定规）；官方镜像做不到的先报用户，不得自行 build 绕过。2026-11-05 已把 4 处有官方在线镜像的换成固定 tag 全名：`nanomuse` app→`ghcr.io/nano-muse/nanomuse:1.0.9`、`openviking`→`ghcr.nju.edu.cn/volcengine/openviking:v0.5.2.1`（去 retag）、`rustfs`→`docker.io/rustfs/rustfs:1.0.0`、`juicefs/mac`→`docker.io/juicedata/mount:ce-v1.1.2`（command 补 `juicefs` 前缀）。

## 白名单（允许 / 例外，除此之外一律按黑名单）

| 类别 | 允许范围 | 依据 |
|---|---|---|
| compose 例外 | `juicefs/`（仅 `docker-compose.mac.yml`）、`openlist/` `rustfs/` `tailscale/`（Mac 本地基建）、`orca/`（共 5 个，均为无 `stack.yml` 的存量 compose） | 完整清单与理由见 `.rules/rules.md`「白名单例外」；`lobehub/` `ngrok/` `openhands/` `paperclip/` `paseo/` `shared/nginx/` 已补 `stack.yml` 走 swarm 部署、不算 compose 例外（其 compose 副本 2026-11-05 已归档到工作区外）；新服务加入须评估确认无 swarm 替代方案 |
| 本地盘数据例外 | ① 数据库/高频热写（postgres/redis/sqlite/请求日志）② 凭证/密钥类 ③ 单文件配置挂载 | 其余文件类数据一律 jfs-ol；单文件配置不能上 FUSE（会变成目录） |
| 节点上合法 yml | ① 上游源码自带 vendor compose（禁止用于部署）② 1Panel 自管 `/opt/1panel/apps/**` | 两类都不是漂移，勿清理 |
| 部署位置 | 默认 ubuntu 算力节点；**仅 P0 允许落 Mac**（兜底位） | `nodes/swarm.md` |
| 记忆/技能主力 | `openviking/` `tencentdb-agent-memory/` `memos-plugin/` 及后续同类：要么不上，上了就是主力，不随意停/迁/重构，调整须先经用户确认 | 数据有状态、丢失难恢复 |
| 新服务选型 | 无状态 HTTP/SSR/API、静态站、D1/KV/R2/Workers AI 优先上 Cloudflare Workers | 选型规则；Workers 部署注意见归档 |

> 白名单服务因技术限制（FUSE 挂载 / apparmor、宿主网络 / TUN、systemd 管理 FUSE）暂不受「唯一编排 = stack.yml」约束；**白名单不豁免黑名单的 1–6 条**（源码、本地构建、`:local`、数据入库等仍禁止）。

## 约定（流程）

- **术语**：「Swarm / Swarm 集群」特指 Mac Mini 管理的 Docker Swarm 集群（ubuntu / ubuntu-home / orbstack 均为 manager），非泛指。
- **每服务独立目录**，唯一编排 = swarm 版 `stack.yml`；新服务/新部署一律 `nodes/stack.sh <service> deploy [node]`。
- **变更闭环**：改仓库 `stack.yml` → 提交 → `nodes/stack.sh <service> deploy <node>` → 远端容器重建生效。节点上直接改 yml 属违规，不落库、下次分发即丢失。
- **改 jfs 挂载后**：必须先在目标节点把旧目录 `rsync` 到 `/docker-data/jfs-ol/<svc>/...`，再部署；否则服务指向空目录。
- **公网**：`*.r9zbjcb.dpdns.org`，主/edge 双隧道，真相源与变更流程见索引表。
- **资源策略**：紧张时优先停 P3（已停顺延 P2），不动 P0。
- **默认凭证**：`admin`，密码不入库（本机 `.codem/memory/local.md`）。
- `container_name` + `restart: unless-stopped` 必填；数据库必填 `healthcheck`。
- **新服务发布端口一律 `ports.mode: host`**（2026-11-15）：集群 `ingress` 网络 ID 在 Leader/worker 间不一致，默认 ingress 模式建容器会 `failed to set up container networking: network ... not found`；单副本钉节点时 host 模式够用且绕开 routing mesh（端口仅任务所在节点可达）。集群没有 traefik 服务，`traefik.*` labels 目前不生效，别拿它当入口。Mac 侧无 docker CLI 时 `nodes/stack.sh` 跑不了，改从 Leader（`liu@ubuntu-home`）把 `stack.yml`+`stack.override.yml` 落到 mktemp，`docker compose config` 渲染（照 stack.sh 的 sed 修 `cpus`/`published`）后 `docker stack deploy --resolve-image=never`，产物即用即删；仓库 `stack.yml` 仍是唯一事实源。详见根 `AGENTS.md` 的「本机已知问题」。
