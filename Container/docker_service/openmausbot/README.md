# openmausbot

milind-soni/OpenMausBot（开源 Grok Bot 替代，带浏览器/虚拟机沙箱）自托管 harness server。P3，钉 UH（ubuntu-home，swarm worker，tier=secondary）。

## 上游与镜像

- 仓库：https://github.com/milind-soni/OpenMausBot（Apache-2.0）
- 官方镜像：`ghcr.io/milind-soni/openmausbot`，每次 main push 打 `sha-<40位>` tag，无版本 tag（桌面版走 GitHub releases，容器无版本号）
- 部署 tag：`sha-ddf0295696b1fde3530c92642351f5c4693eb088`（= main@d… 2026-11-26，与 `latest` 同 digest `sha256:b691e92336d3…`）
- 拉取：ghcr.io 直连被墙，UH 上 `docker pull ghcr.nju.edu.cn/milind-soni/openmausbot:<tag>` 后 `docker tag` 回 `ghcr.io/...`（swarm 拉镜像不走 mirror，`--resolve-image=never`）

## 形态（与上游 compose 的差异）

| 项 | 上游 compose | 本 swarm stack |
|---|---|---|
| 入口 | Caddy 容器 publish 80/443 | 宿主 **8790** 发在 `caddy` 上（host 模式 → 容器 80；server 只听容器内 loopback，必须经 caddy/socket 反代） |
| edge socket 卷 | tmpfs（compose driver_opts） | bind `/docker-data/openmausbot/edge`（stack deploy 不支持 tmpfs；named volume 首挂 root:root 会让容器内 maus 建 socket 无权限，bind 可预 chown 1001:1001；socket 文件 ~1MB、启动即重建，非持久数据） |
| /data | named volume | bind `/docker-data/openmausbot/data`，预 chown 1001:1001（镜像内 maus uid；SQLite/引擎登录态热写，本地盘例外①） |
| HTTPS | Caddyfile `{$DOMAIN}` 自动证书 | 无域名，内网 http；Caddyfile 改 `:80`，OMB_PUBLIC_URL 写 `http://ubuntu-home:8790` |
| 端口 | 宿主 8080 | **8790**（UH 宿主 8080/8081 已被 hermes/k3s 占用） |

容器内拓扑未变：server 只听 `127.0.0.1:8799`，在 edge 卷出 `http.sock`/`hooks.sock`；Caddy 经 socket 反代（SSE flush_interval -1）。宿主 8790 → caddy 容器 80，caddy 经 socket 转给 server；认证模型是 loopback-trust（pair 页即登录），**8790 只许内网访问**（WAN 口已被 nftables DROP，属 Tailscale/svcnet-only 服务）。

## 部署（Mac 无 docker CLI，经 UH 跳板到 manager）

```bash
# 1. UH 上拉镜像（加速源 + retag，见上）；建目录并 chown：
#    sudo chown 1001:1001 /docker-data/openmausbot/{data,edge,caddy-data,caddy-config}
#    Caddyfile 同步到 UH:/docker-data/openmausbot/Caddyfile（bind 源须在任务节点存在）
# 2. 本栈已是 swarm-clean 形态（自带 placement constraint），无需 compose 渲染：
#    base64 下发 stack.yml 到 manager（ubuntu@mini-server，经 liu@ubuntu-home 跳板）mktemp 目录
docker stack deploy --resolve-image=never -c stack.yml openmausbot
#    （勿走 docker compose config 渲染：它会把 published 规范成字符串，stack deploy 拒收）
# 4. 产物即用即删（黑名单 #8：节点上不留部署 yml）
```

## 验证

```bash
# UH 宿主
curl -s http://127.0.0.1:8790/api/health    # 期望含 openmausbot（经 caddy socket 反代）
docker service ps openmausbot_omb openmausbot_caddy   # manager 上，Running 0 errors
```

首次配置：浏览器开 `http://ubuntu-home:8790`（Tailscale 内网）→ pair 页登录（`OMB_SIGNIN_EMAILS` 为空时任何邮箱可首登并成为 admin，登完在 Settings→Remote access 收紧）。

## 实踩坑（首次部署 2026-11-26）

- **宿主入口必须发在 caddy 上**：server 只听容器内 loopback，host 口直发 omb 不通（这正是上游用 Caddy 边车的原因）
- **stale lease**：`/data/.openmausbot/openmausbot-server.lease` 按 boot_id 判「跨机占用」，任务失败重建后残留会阻断启动；`sudo rm` 该文件后 `docker service update --force openmausbot_omb`

## 升级

1. 查上游最新 `sha-<commit>` tag：`https://ghcr.io/v2/milind-soni/openmausbot/tags/list`（token 走 `ghcr.io/token?scope=repository:milind-soni/openmausbot:pull`），或对 GitHub main 最新 commit 验证 `manifests/sha-<commit>` 是否存在
2. UH：pull 新 tag（nju 源）+ retag 回 `ghcr.io/...`
3. 改 stack.yml 的 tag → 提交 → 按上面流程重新 deploy
