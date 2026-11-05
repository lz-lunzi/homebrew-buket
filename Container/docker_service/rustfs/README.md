# RustFS

Rust 实现的高性能 S3 兼容对象存储（https://github.com/rustfs/rustfs）。

## 定位

| 层 | 实现 |
|---|---|
| 服务 | 单节点 `rustfs:local`（本地构建，v1.0.0 musl 静态二进制），S3 API `localhost:9010`，Console `localhost:9011` |
| 消费方 | work-sym 数据湖（DuckDB httpfs 读 parquet）；跟踪池行情/因子/研究产物归档 |
| 分工 | **JuiceFS 后端不走本服务**（元数据引擎已固化 buzz-minio 凭证，见 `juicefs/README.md`）；本服务只放可再生数据，坏桶重灌即可 |

## 本地镜像构建（rustfs:local）

2026-09-29 Docker Hub 及全部配置镜像源不可达（1ms token 端点 404、dockerpull/rainbond 拒连、daocloud blob 停滞、ghcr 无 rustfs 仓库），走 `juicefs:local` 同款方案：GitHub release 二进制经 gh-proxy 取回本地构建（实测 gh-proxy ~10MB/s）：

```bash
curl -sL -o rustfs-musl.zip "https://gh-proxy.com/https://github.com/rustfs/rustfs/releases/download/1.0.0/rustfs-linux-aarch64-musl-v1.0.0.zip"
unzip -o rustfs-musl.zip -d rustfs-bin/   # 得到 rustfs / rustfs-cli（aarch64 musl 静态）
docker build -t rustfs:local -f Dockerfile .   # Dockerfile: alpine + COPY rustfs-bin/* + ENTRYPOINT ["rustfs"]
```

注意：release tag 无 v 前缀（`1.0.0`）。升级版本改 URL 版本号重建，`docker compose up -d --force-recreate`。二进制不入 git（223MB），repo 内只留 Dockerfile 与本说明。

## 凭证

默认约定（见 `.rules/rules.md`）：`admin` / `[REDACTED]`。

## 桶

| 桶 | 用途 |
|---|---|
| `work-sym-lake` | 行情 parquet（ohlcv/）、因子、journal 归档 |

建桶（复用 buzz-minio 自带 mc）：

```bash
docker exec buzz-minio mc alias set rustfs http://host.docker.internal:9010 admin '[REDACTED]'
docker exec buzz-minio mc mb --ignore-existing rustfs/work-sym-lake
```

## 运维

- 健康检查：`curl http://localhost:9010/health`
- 数据目录：`./data`（bind mount，禁止命名卷）
- 网络：显式网段 `10.90.4.0/24`（Docker 默认地址池已耗尽，10.90.1-3 已占）
- 仅本机消费，无公网路由，不进 cloudflared
