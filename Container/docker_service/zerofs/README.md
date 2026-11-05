# zerofs — ubuntu-1 存储栈（2026-10-09 部署，2026-10-11 目录由 `zerofs-ubuntu/` 更名 `zerofs/`）

> **2026-10-11 状态：已无消费者，可退役。** 原消费者 hermes/openclaw 均已切 JuiceFS（`/docker-data/jfs-ol`）。保留本文档作为「zerofs 为何接不了网盘」的结论存档，勿再尝试该路线。

与 Mac 侧 `juicefs/` **各自独立、互不共享、不跨机备份**（2026-10-09 定案）。

## 架构

```
消费容器 ──bind──▶ /docker-data/zfs（FUSE 挂载点）
                        │ zerofs mount（9P unix socket）
                        ▼
              zerofs 2.3.5（宿主 systemd，apt 装，log-structured FS）
                        │ S3 API（加密 XChaCha20 + zstd）
                        ▼
              SeaweedFS 3.99（宿主 systemd，单二进制，S3 9110）
              bucket: zerofs，prefix: u1
              数据：/docker-data/zerofs-ubuntu/seaweed（本地盘，路径名沿用未改）
```

| 组件 | 端口 | 服务名 |
|---|---|---|
| SeaweedFS S3 API | 127.0.0.1:9110（仅 loopback，2026-10-11 起显式钉死） | `u1-seaweedfs` |
| SeaweedFS master/volume | 9333 / 9113 | （同进程） |
| ZeroFS NFS / rpc / Web UI | 2049 / 7000 / 9115 | `zerofs` |
| ZeroFS 9P | unix socket `/run/zerofs/zerofs.9p.sock` | `zerofs` |
| FUSE 挂载点 | `/docker-data/zfs` | `u1-zerofs-mount` |

## 坑（踩过）

- ghcr.io / quay.io / docker.io 镜像在 ubuntu 全部拉不动（墙+mirror 故障），故本栈**全部宿主 systemd**，不经 Docker
- SeaweedFS **4.48 S3 网关有 panic bug**（iceberg 组件崩），用 3.99
- zerofs.service 是 `ProtectSystem=strict` 沙箱：unix socket 只能放 `RuntimeDirectory=/run/zerofs` 内，放 /tmp 会静默创建失败
- 内核 NFS 客户端连不上 zerofs 的 NFS（Protocol not supported），实际挂载走 **9P + `zerofs mount` FUSE**
- 9P TCP 端口 5565 被 docker-proxy 占用（5564 被 1Panel 占），socket 路径见上表
- **`weed server` 绑定行为**：默认双绑 `127.0.0.1` + LAN IP（`-ip` 跟随 hostname 解析），并非纯 loopback；容器（swarm overlay）访问不到 loopback，但 LAN 可达 9333/9116 等无鉴权口
- **`weed server` 默认 `-volume.max=8`**：8 个卷配额满后新 collection（新 S3 bucket）分配不到卷，PutObject 报 `no free volumes`，已改 `-volume.max=0`（2026-10-11，磁盘为真实上限）
- SeaweedFS S3 匿名放行（空 IAM）：绑 0.0.0.0 后 9110 对 LAN/Tailscale 无鉴权可写，属内网信任环境妥协

## 运维

- 改配置：编辑 `config/zerofs.toml`（本仓库）→ `scp` 到远端 `/etc/zerofs/config.toml`（属主 `zerofs:zerofs`，600）→ `sudo systemctl restart zerofs`
- 凭证：远端 `/etc/zerofs/zerofs.env`（600，root），不入仓库；SeaweedFS 匿名放行（空 IAM）
- 重启顺序：`zerofs` → `u1-zerofs-mount`（Requires 已声明，正常自动）
- 挂载属主：子目录须 chown 对应容器 uid（openclaw=1000、hermes=10000）
- systemd 单元副本在 `systemd/`（远端 `/etc/systemd/system/` 为准）

## zerofs → openlist S3 后端实测（2026-10-09，结论：不可行）

第二实例 `zerofs-openlist.service`（配置 `config/zerofs-openlist.toml`）尝试把 ZeroFS 接到 openlist u1 的 S3 网关（:5246），**启动即失败，永远无法挂载**，已 disable 保留配置备查。三层证据：

1. OpenList 官方文档：S3 网关只支持 list/get/put/del
2. boto3 正负向实测：**条件写头全部被忽略**——错误 ETag 的 `If-Match` 照样写入、已存在对象的 `If-None-Match:*` 也照样写入（伪支持，不做 CAS 校验）；配了 redis conditional_put（`RedisConditionalStore`）也一样
3. zerofs 2.3.5 启动时 `storage_compatibility` 检查直接拒绝（`PutMode::Update (If-Match) rejected the current version`），无 skip 配置项

**结论**：zerofs 的 log-structured 元数据强依赖 S3 条件写（CAS），openlist 的 GoFakeS3 模拟层做不到；想要 POSIX 挂载网盘，只能等 openlist 上游支持条件写，或换支持完整 S3 语义的后端（SeaweedFS 可以，但那数据还是本地盘，失去网盘意义）。openlist u1 作为**普通冷归档 S3**（restic/脚本直写对象）仍可用，只是不能当 POSIX 文件系统底座。

**rclone 中间层也救不了**（2026-10-09 实测 rclone v1.75.1 `serve s3`）：条件写头同样被忽略——错误 ETag 的 `If-Match` 照样写入、已存在对象的 `If-None-Match:*` 也照样写入。rclone serve s3 本身也是最小 S3 门面（和 GoFakeS3 同类），不实现 conditional writes；即使实现，其后端是 WebDAV/网盘 API，check-then-set 两步竞态依然存在。**openlist + rclone + zerofs 链路死刑，勿再试**。

## 部署记录

- zerofs 2.3.5：apt 源 `pkgs.zerofs.net`（国内直连 OK）
- SeaweedFS 3.99：GitHub release 经 `gh-proxy.com` 下载单二进制
- 验证（2026-10-09）：FUSE 挂载读写 ✅；S3 bucket 对象落盘 ✅；uid1000/uid10000 写入属主正确 ✅

## 对外暴露的教训（2026-10-11）

- 曾为 octop S3 临时加 `-ip.bind=0.0.0.0` 对外；安全审计实测空 IAM 下 master 9333/filer 9116/volume 9113/S3 9110 **全部无鉴权暴露 LAN**（filer 可浏览全部文件、master API 可删卷、S3 匿名可读写），已收回
- 最终 unit：显式 `-ip=127.0.0.1 -ip.bind=127.0.0.1 -volume.max=0`，全端口仅 loopback。**两个坑：①只设 `-ip.bind=127.0.0.1` 不设 `-ip` 会把组件互联弄断（volume 连 master 走 `-ip` 默认 LAN IP 被自己的绑定拒绝，S3/filer/volume 起不来，zerofs 数据面断）——两者必须一起设；②都不设时默认双绑 loopback + LAN IP，不是想象中的纯 loopback**
- octop 的 S3 已改用 openlist u1 S3 网关 5246（bucket `octop` → 阿里云盘 `/ali/octop`），SeaweedFS 现只服务本机 zerofs
- `-volume.max=0`（默认 8 卷上限，新 bucket 报 `no free volumes`）保留
- `u1-seaweedfs` restart 会短暂中断 zerofs FUSE 数据面；重启后 ~30s S3/filer 才完全就绪，期间 zerofs 写会失败（**2026-10-11 起已无容器消费者，影响仅限本栈自身**）
