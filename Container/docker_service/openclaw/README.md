# OpenClaw

OpenClaw 的 Docker Compose 部署配置。

## 快速开始

```bash
mkdir -p openclaw/{config,workspace,auth-profile-secrets}
cd openclaw
docker compose up -d
```

## 服务

| 服务 | 端口 | 说明 |
|------|------|------|
| openclaw-gateway | 18789 | Gateway 主服务 |

## 目录结构

```
openclaw/
├── docker-compose.yml   # 服务定义
├── config/              # OpenClaw 配置目录
├── workspace/           # 工作区数据
├── auth-profile-secrets/ # Auth profile 密钥
├── scripts/cleanup-tmp.sh # tmp/cache 清理脚本
└── README.md            # 本文件
```

## 配置要点（2026-09-28 优化）

- 模型链：`agents.defaults.model` 用对象形式 `{primary: router/auto, fallbacks: [router/auto/best-fast]}`，router 间歇鉴权失败时自动降级到 omniroute（与主链 9router 上游互备；勿用网关不存在的模型名如 `free`）
- nostr 渠道/MCP/插件均已 disabled：buzz relay（`wss://buzz.r9zbjcb.dpdns.org`）已停，配置保留待 buzz 恢复后改回 `enabled: true`
- `gateway.publicOrigin` = `https://openclaw.r9zbjcb.dpdns.org`（per-requester MCP OAuth、session card 需要）
- `gateway.auth.rateLimit`：10 次失败/60s，锁定 5 分钟，loopback 豁免（域名公网可达，防爆破）
- 鉴权 token 只在 `config/openclaw.json` 的 `gateway.auth.token`（勿再往 compose 加 `OPENCLAW_GATEWAY_TOKEN`，无效且易混淆）
- `config/openclaw.json` 支持热重载（默认 hybrid 模式），多数改动无需重启容器；compose 变更需 `docker compose up -d`

## 公网 403 排障（2026-10-11 踩坑，域名打不开的真实原因）

openclaw 经 cloudflared 代理对外时，**403 必须先看 response body，不能想当然当成「token 鉴权正常」**：

| body 里的 type | 含义 | 处理 |
|---|---|---|
| `proxy_attribution_required` | 缺 `gateway.trustedProxies`，gateway 无法归属真实客户端 IP，**直接拒连** | 补 trustedProxies（见下） |
| 缺/错 token | 才是鉴权问题 | 走 token 流程 |

**本次故障与修复**：`openclaw.r9zbjcb.dpdns.org` 全站 403，body 为
`{"error":{"message":"Proxy client attribution is required...","type":"proxy_attribution_required"}}`。
服务本身健康（容器 Up、18789 监听、`/healthz` 200），纯配置缺失。

**peer IP 实测方法**（cloudflared 与 openclaw 在**不同 docker network**，cloudflared 走 `host.docker.internal:18789`，openclaw 看到的 peer 是**自己所在网络的网关**，不是 cloudflared 容器 IP）：

```bash
# 18789 = 0x4965；01041FAC 小端序即 172.31.4.1
docker exec openclaw-gateway sh -c "grep -i ':4965 ' /proc/net/tcp | awk '{print \$3}' | sort | uniq -c"
```

**修复**（用官方 CLI，勿手改 JSON——该文件 2026-10-09 曾因写坏致 gateway 段丢失）：

```bash
docker exec openclaw-gateway node dist/index.js config set \
  gateway.trustedProxies '["172.31.4.1/32"]' --strict-json --dry-run
docker exec openclaw-gateway node dist/index.js config set \
  gateway.trustedProxies '["172.31.4.1/32"]' --strict-json
docker exec openclaw-gateway node dist/index.js config validate
```

schema 定义：`gateway.trustedProxies` 为字符串数组（CIDR/IP 白名单），官方要求「keep this list narrow」——**只放那一个网关 /32**，勿放宽到网段。改后**热生效、无需重启**（CLI 明确提示 "apply without restarting the gateway"），写入后需校验文件未截断（`gateway.token` 是否还在）。备份：`config/openclaw.json.bak.20261011`。

**两个遗留风险**：
1. `172.31.4.1` 是 docker 给 `openclaw_default` 网络分的网关 IP，**网络重建后可能变**——若又 403，按上面的方法重抓 peer 再更新
2. 该配置存在 node 本地 `/docker-data/openclaw/config/`（gitignored、按例外不上云盘）。若 openclaw 日后 swarm 化飘到别的节点，**新节点没有这份配置，会再次 403**
3. README 原记录的 `gateway.publicOrigin = https://openclaw.r9zbjcb.dpdns.org` 在当前 `openclaw.json` 里**已不存在**（疑 2026-10-09 crash loop 时丢失）。Control UI 可用，但 per-requester MCP OAuth / session card 依赖它，需要时补回

## Control UI 来源白名单（2026-10-11）

**症状**：Control UI 报「浏览器来源不被允许 / Gateway 在接受 Control UI 连接之前拒绝了此页面来源」，日志 `reason="origin not allowed"`。

**修复**：`gateway.controlUi.allowedOrigins` 加入浏览器访问的完整 origin（非通配符），当前值
`["https://openclaw.r9zbjcb.dpdns.org", "http://localhost:18789"]`。**换域名/加访问入口时须同步**。

- 该项 2026-10-11 之前从未配置（`controlUi: null`），公网域名访问 Control UI 必配
- 改后需 `docker restart openclaw-gateway`（此项不走热重载）
- 本次经容器内 node `JSON.parse/stringify` 修改并验证文件完好（比 CLI `config set` 直白，注意勿用 sed 手改——该文件曾因写坏丢过 gateway 段）；备份 `config/openclaw.json.bak.origins`

## Control UI WebSocket 连接失败（2026-10-11 g_007）

**症状**：浏览器连 `wss://openclaw.r9zbjcb.dpdns.org/` 报 `closed before the connection is established`；gateway 事件循环严重 degraded（ELU 0.999、心跳延迟 30s+、所有请求 5-35s）。

**根因**：容器内 `github.com`/`raw.githubusercontent.com` 被墙（SNI 阻断，fetch 卡满 5s 超时），gateway 的 update/identity/cron 流程反复访问 GitHub（如 `api.github.com/repos/.../releases/latest` 更新检查），每次 5s 超时串行拖死事件循环，ws 握手 20s 内无法完成。注意 `api.openclaw.org`/`registry.npmjs.org` 不被墙、容器内无 wget/curl——测外部域名用 `docker exec <容器> node -e "fetch('https://…')…"`。

**修复**：`docker-compose.yml`/`stack.yml` 的 `extra_hosts` 把 6 个 GitHub 域名指 `127.0.0.1` 毫秒级快速失败（实测 5005ms→36ms ECONNREFUSED），被墙功能本就不可用、无损失。慢日志从每分钟十几条归零。

**切 swarm 版的三个坑**（2026-10-11 从 compose 切 `stack.sh` 部署）：

1. **healthcheck 启动窗口**：gateway 启动序列（docker-entrypoint → `doctor --fix` → bootstrap，日志可见 select-environment 7s + pre-bootstrap 6s + database-readiness 20s+）共需 1-2 分钟，swarm 在 start_period 20s + 5×30s 后判死杀任务 → 死循环（compose 不杀容器所以从未暴露）。修复：`start_period: 240s`、`timeout: 10s`
2. **state 单写者锁 vs 滚动更新**：openclaw 有 gateway state ownership 锁（`GatewayLockError`），swarm 默认 start-first 滚动更新时新旧任务并存、新任务抢不到锁即退，`update paused` 服务 502。修复：`deploy.update_config.order: stop-first`（两份 yml 已固化）
3. **trustedProxies peer 变化**：routing mesh 下 gateway 看到的 peer 是 ingress 网络 IP `10.200.0.2`（compose 时代为 `172.31.4.1`），不补则全站 403 `proxy_attribution_required`。现值 `["172.31.4.1/32", "10.200.0.2/32"]`；`10.200.0.2` 为 ingress 固定基础设施 IP（非任务容器 IP），重启不变

**运维提醒**：改 yml 多行块后必须 `docker compose config` 验证（exit code 用 `; echo $?` 判，勿用 `| head` 链——head 恒 0 会掩盖失败）；本文件服务属性为 4 空格缩进，编辑工具的宽容缩进匹配已两次搞坏此 yml，改结构建议 python 按内容锚点重写。

## wss 连接超时三层根因（2026-10-11 g_012，NSURLErrorDomain -1001）

Mac 客户端连不上 wss，逐层排除（网络/proxy env/FUSE/跨进程锁/fsync 全部清白）后定位出三层叠加根因：

1. **内存压力**：heap 640M 顶满 → GC 拖垮事件循环。修复：`--max-old-space-size=1400` + 容器 memory 2G（commit `05837052`）
2. **CPU 配额 1 核 + CFS throttling**：9 worker + sidecar 挤 1 核配额，cgroup `nr_throttled` 508 次。修复：`cpus: '4.0'`
3. **256 核裸机上 `os.cpus()` 单次调用 1.5-5 秒**（uv_get_cpus 读 `/proc/cpuinfo` 462KB，内核 seq_file 每次重新生成 256 核全量信息极慢；Mac 8 核毫秒级所以 compose 时代无症状）。gateway liveness 采样器 `readHostCpuTimes` 高频调用它，主线程与 sqlite worker 各被卡 2-5 秒 → healthz 3s、事件循环延迟恒 5.2s、sqlite 事务持有 5s（busy_timeout 排队）、ws 握手 5s 超时。诊断手段：`kill -USR1` 开 node inspector + Debugger.pause 循环栈采样（90/90 样本停在 `readHostCpuTimes`）

**修复 3**：`cpu-patch.js` 缓存首次 `os.cpus()` 结果，经 `NODE_OPTIONS=--max-old-space-size=1400 --require /home/node/.openclaw/cpu-patch.js` 注入（主进程与 worker_threads 均生效）。补丁源在本仓库 `openclaw/cpu-patch.js`，**部署时须 sudo cp 到 ubuntu `/docker-data/openclaw/config/`（即容器内 `/home/node/.openclaw/`，该目录 zhangliu 无写权限）**。代价：cpuCoreRatio 恒 0（仅诊断指标），功能无损。

**验证**：healthz 内网 1ms / 公网 0.6-1.3s、ws 握手 157ms、慢事务归零。

**遗留**：客户端 `token_mismatch`——Mac 客户端 token 与 `gateway.auth.token` 不符，连接被 1008 拒（与服务端无关），需在客户端更新 token。

## 维护

- 清理临时缓存（7 天前文件）：`./scripts/cleanup-tmp.sh`，可加 `--dry-run` 预览
- heartbeat 间隔现为 5m（官方默认 30m-1h），如觉 token 消耗高可 `openclaw config set agents.defaults.heartbeat.every "30m"`

## 参考

- 上游仓库: https://github.com/openclaw/openclaw
- 加速镜像: `ghcr.nju.edu.cn/openclaw/openclaw:latest`
