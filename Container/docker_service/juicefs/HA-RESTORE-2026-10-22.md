# JuiceFS HA 紧急恢复记录（2026-10-22，Asia/Shanghai）

## 根因（为何选不出 leader）
1. **Redis Sentinel**：挂载 URL 曾钉 UH 两票 + ubuntu 一票；UH 离线后存活 Sentinel &lt; quorum 2，无法 failover；同时 master 6390 进程本身已消失。
2. **Swarm**：仅剩 Mac/OrbStack 单 Manager（Drain），无 Raft 多数派。

OpenList 通道当时仍活（Mac:5244/5246），不是主因。

## 阶段 1 已完成（紧急恢复）
| 项 | 状态 |
|---|---|
| 备份 | ubuntu `/docker-data/juicefs/redis.bak-20261022041050` |
| Redis master | 容器 `jfs-redis-ubuntu`（host net `:6390`），AOF 加载 **db1≈335434 keys**，原数据目录未清空 |
| S3 桥 | 容器 `jfs-s3bridge`：`127.0.0.1:5246` → Mac `100.123.159.113:5246`（OpenList） |
| 挂载 | systemd `juicefs-ol-mount` 已挂 `/docker-data/jfs-ol`，读写验证通过；**当前进程为直连** `redis://127.0.0.1:6390/1` |
| wrapper | `/home/zhangliu/fixjfs/wrapper.sh` 已改为下次 restart 走 **双 Sentinel URL**（见下） |

验证摘要：
```
findmnt /docker-data/jfs-ol  → JuiceFS:jfs-ol-test
df -h /docker-data/jfs-ol    → ~29G used
redis-cli -p 6390 -a $PASS -n 1 DBSIZE → ~335k
juicefs status redis://:$PASS@127.0.0.1:6390/1 → OK
```

## 阶段 2 部分完成（UH 仍离线）
| 组件 | 位置 | 说明 |
|---|---|---|
| master | ubuntu `jfs-redis-ubuntu` :6390 | role:master |
| replica | Mac `jfs-redis-replica` :6390 | announce `100.123.159.113:6390`，link=up |
| Sentinel #1 | ubuntu `jfs-sentinel` :26379 | **禁止**再在同机起第二票 |
| Sentinel #2 | Mac `jfs-sentinel-mac` :26379 | 与 ubuntu 互见 |
| Sentinel #3 | **UH 待补** | `100.100.36.90:26379` |

- quorum=2；**两机各一 Sentinel 只能扛「进程级」故障**——整机挂掉仍会丢多数派，**节点级 HA 必须等 UH 第三票**。
- 下次 `systemctl restart juicefs-ol-mount` 将使用：
  `redis://:PASS@jfs-master,100.82.246.114:26379,100.123.159.113:26379/1`
  + `SENTINEL_PASSWORD`（与 requirepass 相同）。
- **勿**在 ubuntu 再起 `26380` 凑数（本次故障模式：两票钉同一台）。

## UH 回线后补齐步骤
1. SSH `ubuntu-home`（`100.100.36.90`），确认 Tailscale 互通。
2. 起 Redis replica（可选，或仅 Sentinel）：
   ```bash
   docker run -d --name jfs-sentinel-home --restart unless-stopped --network host \
     -v /docker-data/juicefs/sentinel:/data redis:7-alpine redis-sentinel /data/sentinel.conf
   ```
   `sentinel.conf`：`monitor jfs-master 100.82.246.114 6390 2`，`announce-ip 100.100.36.90`，`announce-port 26379`，auth 同 PASS。
3. 更新 ubuntu wrapper / UH unit 挂载 URL 为三 Sentinel：
   `...,100.82.246.114:26379,100.123.159.113:26379,100.100.36.90:26379/1`
4. UH 上起 `jfs-s3bridge`（socat → 有 OpenList 的节点）+ `juicefs-ol-mount`（跨机挂载**不要** `--writeback`）。
5. Swarm：把 UH 加回 Manager，凑满 3 Manager；Mac 保持 Leader 或按运维策略调整 Availability。

## Swarm / 依赖容器
- 现网 swarm 仅 `9router`、`cloudflared`；9router **未** bind `/docker-data/jfs-ol`，无需 rebuild。
- 若日后重挂 FUSE：跑 `juicefs/rebuild-dependents.sh run`（Mac）。

## 剩余风险
- 挂载仍直连至下次 restart；双 Sentinel + quorum=2 **不能**在整机宕机时自动选主。
- S3 依赖 Mac OpenList；ubuntu OpenList 未起，桥 SPOF 在 Mac。
- `sudo` 在 ubuntu 对 zhangliu 要密码；本次 redis/sentinel/s3bridge 均用 docker，挂载靠改 wrapper + systemd 自重启。
- Sentinel 可能短暂记得旧 replica `100.123.159.113:6379`（s_down），可忽略或 `SENTINEL RESET jfs-master`。
- redis 密码与历史一致：见 gitignored 凭证层（勿入库明文到公开仓库）。

## 容器速查
```bash
# ubuntu
docker ps --filter name=jfs-
# Mac
docker ps --filter name=jfs-
```
