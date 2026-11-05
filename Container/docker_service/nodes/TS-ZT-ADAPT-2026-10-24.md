# Tailscale 换号后基础设施修复 2026-10-24（承接 TS-ZT-ADAPT-2026-10-23.md）

## 已修
| 组件 | 改动 |
|--|--|
| swarm | manager 旧广播 100.110.114.21 不可改，已重建：`swarm init --advertise-addr 100.123.159.113`；worker 用 --advertise-addr 各自 TS IP 加入；label tier: ubuntu=primary / ubuntu-home=secondary / orbstack=edge；svcnet overlay 重建 |
| openlist(ubuntu) | 栈随重建丢失，`stack.sh openlist deploy ubuntu` 恢复（jfs-ol 真 S3 后端；Mac openlist 实例 s3.enable=false，不能当后端） |
| jfs-s3bridge(ubuntu) | 已删：openlist ingress 发布 5246，127.0.0.1:5246 直达 |
| jfs-redis-replica(Mac) | docker run 重建：replicaof 100.82.246.114，announce/端口绑 100.123.159.113 |
| sentinel ×2 | 运行时 SENTINEL REMOVE+MONITOR jfs-master 100.82.246.114 6390 2，announce-ip 换新，flushconfig 落盘；ckquorum OK |
| ubuntu ts-input | tailscaled 链只放行 lo saddr 旧 IP，自环访问 100.82.246.114 被 drop；手插 nft 规则（**非持久**，tailscaled 重启后自愈或需重插） |
| 挂载 URL | ubuntu wrapper.sh、ubuntu-home juicefs-ol-mount.service 的 sentinel 列表改 MagicDNS FQDN（短名 ubuntu 被 /etc/hosts 劫持为 127.0.1.1，必须用 FQDN） |
| docker context(Mac) | ubuntu-1 / ubuntu-home 改 ssh://user@主机名 |
| ubuntu-home ~/.bashrc | 交互检查前加 brew bin，非交互 ssh 可找到 docker（stack.sh 远程 pull 依赖） |
| 栈恢复 | freellmapi / hermes / magpie / omniroute @ubuntu-home |
| swarm 3 manager | 重建后只剩 orbstack 1 个 manager；`docker node promote ubuntu ubuntu-home` 恢复 3 manager（raft 地址均为 TS IP:2377，容忍 1 台挂） |
| lobehub_searxng | memory limit 64M→512M（64M 实测顶满 99%） |

## 遗留
- ubuntu 上 compose 版 omniroute（/opt/1panel/docker/compose/omniroute，宿主 20129）与 swarm omniroute 并存，归属待定
- 9router_standalone / cloudflared / buzz,lobehub,multica postgres 为 service create 直建（另一会话 10-24），未收编 stack.yml
- ubuntu /etc/systemd/system/k3s.service 仍含 100.113.73.61
- UH 第三票 sentinel 未补（两票只扛进程级故障）

## 追加：openviking 迁 Mac + Mac 侧 jfs-ol 挂载（2026-10-24 夜）
| 组件 | 改动 |
|--|--|
| Mac `jfs-ol-mount-mac` | `juicefs/docker-compose.mac.yml`：元数据改 sentinel（`jfs-master,100.82.246.114:26379,100.123.159.113:26379`，OrbStack VM 无 MagicDNS 只能写 TS IP），密码读 gitignored `juicefs/.secrets.env`（`META_PASSWORD`/`SENTINEL_PASSWORD`），`--bucket` 覆盖（元数据里是 127.0.0.1:5246），加 `--get-timeout 300 --io-retries 3 --cache-size 5000` |
| openviking | 钉 `orbstack`，`openviking:v0.5.2`（0.5.1.1→0.5.2），usage_audit 挂本地盘，start_period 15m；orbstack 节点 Drain→Active |
| 数据修复 | 176 个 S3 缺失文件从 Mac 10-11 旧副本写回；`vectordb` 移为 `vectordb.broken-202610241647` 待重建 |
| cloudflared | openviking origin 改 `100.123.159.113:1933`（避开 ubuntu 宿主 `ov-ua-proxy` 环路） |
| 待办 | 其它 jfs-ol 目录未扫描坏对象；`ov-ua-proxy` 目前仍转发公网域名（openviking 在 Mac 时可用）；`ovcli.conf` 的 api_key 与 users.json 不匹配待核 |
