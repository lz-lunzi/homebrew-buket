# k3s —— FUSE-in-pod 可行性验证（实验方案）

> 路径相对 `Container/docker_service/`（工作区根）。**本目录是评估用实验资产，不是正式编排**：不进 `nodes/stack.sh` 部署体系，不改变「唯一编排 = swarm 版 stack.yml」的约定（`.rules/rules.md`），不随生产栈发布。

## 为什么要做

`nodes/swarm.md`「坑」区实锤：**FUSE 挂载无法进 Swarm**——`stack deploy` 忽略 `privileged`/`devices`/`security_opt`，docker-default apparmor 挡 mount syscall，结论是「FUSE/宿主级挂载继续 systemd，别尝试 swarm 化」。

k3s 的 `privileged: true` 隐含 SYS_ADMIN + 全设备 + apparmor unconfined，能在 pod 内直接跑 JuiceFS FUSE，是 Swarm 做不到的能力。本方案验证三件事：k3s 单节点与现有 Swarm / systemd FUSE 共存、FUSE 挂载能否进编排、jfs-ol 数据在 k8s 负载下的读一致性 / 持久性 / 自愈（针对 `juicefs/README.md` 记录的 2026-10-12 缓存读损坏 bug）。

## 文件

| 文件 | 作用 |
|---|---|
| `k3s/install.sh` | 单节点 k3s server 安装（root，节点上跑）：预检 → 内核模块 → `registries.yaml` 镜像源 → CN mirror 安装（disable traefik/servicelb/metrics-server）→ 等 Ready → kubeconfig → 预拉镜像 → Swarm 共存回归。细节见脚本内注释 |
| `k3s/uninstall.sh` | 只清 k3s 自身（systemd / iptables KUBE 链 / `/var/lib/rancher`），不碰 docker / swarm / 1Panel |
| `k3s/verify.sh` | Mac 侧经 ssh 驱动的 10 个 stage：`preflight` `deploy` `safety` `persistence` `inpod` `speed` `heal` `heal-post` `summary` `clean`；`all` 串跑前 7 个再汇总。`K3S_VERIFY_NODE` 可覆盖默认节点 |
| `k3s/manifests/00-namespace.yaml` | 验证命名空间 `k3s-verify` |
| `k3s/manifests/10-core.yaml` | nginx over jfs-ol：`hostPath type: Directory` fail-closed（等价 `nodes/stack.sh` 的 FUSE 守卫）、探针走 FUSE 驱动重挂自愈、`Recreate`、300s startupProbe、NodePort 30080 |
| `k3s/manifests/20-fuse-inpod.yaml` | 核心对照：`privileged: true` pod 内 `juicefs mount`，验证 Swarm 做不到的 FUSE-in-pod；文末附 k3s ≥1.31 的硬化变体（`SYS_ADMIN` + apparmor unconfined + `/dev/fuse`） |

## 节点现状（2026-11-05 只读核实）

| 项 | 值 |
|---|---|
| ubuntu 节点 Tailscale IP | `100.82.246.114`（本机 `tailscale status` + 节点 `tailscale ip -4` 双重确认；旧 `100.113.73.61` 已不在 tailnet） |
| k3s | 已安装 `v1.36.5+k3s1`，但 `systemctl is-active k3s` = **inactive**（6443 / 10250 / 30080 均未监听） |
| 节点 `/etc/systemd/system/k3s.service` | `ExecStart` 里 `'--node-ip' '100.113.73.61'` **仍是旧 IP**；`k3s.service.env` 无 IP 残留。即 `nodes/TS-ZT-ADAPT-2026-10-24.md` 记的遗留，至今未修 |
| Docker Swarm | 该节点现为 **worker**（`docker node ls` 报 not a swarm manager），与 `nodes/swarm.md` 里「ubuntu-1 = manager Leader」的旧记录不符；worker 上 `docker service ls` 为空，Swarm 健康度与 P0（4001 / 20131）须在 manager 节点复核 |
| `juicefs-ol-mount` | active |

> ⚠️ **重新启用 k3s 前必须先改节点 unit 的 `--node-ip`**，否则绑到已失效的旧地址起不来。改 unit 属节点侧变更，按变更闭环走；本目录脚本不代为修改，本轮「本地方案整理」也未触碰节点。

## IP 约定

下列 5 处硬编码的是 ubuntu 节点当前 TS IP `100.82.246.114`：
`k3s/install.sh` 的 `NODE_IP`、`k3s/verify.sh` 的 `NODE` / `SVC_URL`、`k3s/manifests/20-fuse-inpod.yaml` 的 `--bucket` 与 redis URL。TS 换号时须同步改这几处，并同步节点 `k3s.service` 的 `--node-ip`。`verify.sh` 可用 `K3S_VERIFY_NODE=ubuntu` 走 ssh config 的 MagicDNS 主机名，避免再散落 IP。

## 已知 gap（重跑验证前必读）

1. **无实测结论沉淀**：本机无 `k3s-verify/results.env`，`verify.sh summary` 是模板话术而非实测数字。方案设计完成、结论未闭环；跑完 `all` 后据实更新本节。
2. **inpod 挂载与当前 jfs 基线冲突**：`20-fuse-inpod.yaml` 直连 `redis://<ip>:6390/1`（master），未走 sentinel、未带认证；`juicefs/README.md` 现行基线是 sentinel HA URL + `SENTINEL_PASSWORD`，且明确「禁止直连 6390——failover 后 6390 沦为只读 slave，全部 jfs 写 IO error（10-17~20 实踩）」。重跑前需对齐为 sentinel URL，凭证走 gitignored 文件、不入库。
3. **镜像兜底路径**：`install.sh` 的 `docker save | k3s ctr ... import` 是**同节点** docker → containerd 兜底（containerd 不继承 docker daemon 的 mirror），不是 `.rules/rules.md` / 黑名单 #3 禁止的「`docker save|load` 跨节点中转」；镜像源可用时应优先 `k3s ctr ... pull`。
4. **`privileged: true` 仅限验证**：非生产部署形态；当前 v1.36.5 满足硬化变体的 k3s ≥1.31 要求，正式化前改用 `20-fuse-inpod.yaml` 文末变体。
5. **共存回归的前提**：`verify.sh` 的 Swarm 0/N 与 P0 端口检查假设节点是 manager；按上表现状是 worker，这两项结果不能当作全集群健康结论。

## 规则符合性（纳入 git 前核查）

- 镜像均为 Docker Hub 官方镜像、固定 tag：`busybox:1.36`、`nginx:1.27-alpine`、`juicedata/juicefs:v1.4.1`；manifest 用 k8s 惯例短名，`install.sh` 的 `norm_ctr`/`norm_mir` 会规范化成 `docker.io/library/...` 再拉取。无 `Dockerfile` / `build:` / `:local`。
- 脚本里的 `/usr/local/bin/kubectl.bak-k3s` 是节点上 k3s symlink 覆盖 kubectl 前的运行期备份，不是仓库内 `*.bak` 备份堆积（黑名单 #12）。
- 无源码树、无运行时数据（`data/`、`logs/`、`cache/`、DB）、无 `.example` 副本；全部是编排 / 验证定义文件。
- 未新增 compose；本目录 manifest 是 k8s 验证工件，不进 `nodes/stack.sh` 部署体系。
