# OpenConnector

Agent 连接器网关（[oomol-lab/open-connector](https://github.com/oomol-lab/open-connector)）：1400+ SaaS provider、15000+ Action，OAuth 凭据托管，SDK/CLI/MCP/HTTP 接入。

- **主实例 = Cloudflare Workers**：`https://connector-cf.r9zbjcb.dpdns.org`（免本机开机依赖，oo CLI 已指向它）
- 热备 = Docker 自托管：端口 `8398:3000`，公网 `https://connector.r9zbjcb.dpdns.org`，数据 `./data`（SQLite），镜像 `ghcr.1ms.run/oomol-lab/open-connector:latest`（ghcr 加速）
- token 两实例共用（真实值见 gitignored stack.override.yml）；连接（connections）/OAuth 配置/运行日志各自独立存储，**不互通**——配 OAuth 凭据、建连接、建持久 runtime token 都去主实例

## Cloudflare Workers 主实例

- 地址：`https://connector-cf.r9zbjcb.dpdns.org`（workers.dev 本机被墙，绑自有域名访问；Dashboard 绑定于 Worker `open-connector`）
- 源码：`cf-workers-src/`，配置 `cf-workers-src/wrangler.local.jsonc`（D1 `open-connector` id `01b45046-6daf-43a5-b04d-f068e4ef1540`，KV transit `698a15b01dc849c2874181f677d942c6`）
- Secrets：admin/runtime token 与 Docker 侧相同；`OOMOL_CONNECT_ENCRYPTION_KEY` 相同
- 升级（2026-10-23 起，cf CLI + BOS）：
  ```bash
  cd cf-workers-src
  npm run generate:catalog && npm run build:web && node scripts/copy-catalog-assets.ts
  node scripts/build-cf-output.mjs   # esbuild 打包 + catalog/search-index assets → .cloudflare/output/v0（BOS）
  cf deploy --prebuilt --dry-run     # 验证 Build Output
  cf deploy --prebuilt
  ```
  （D1 迁移：`cf d1 query <db-id> --sql` 手动跑新迁移；secrets 已在 Worker 上，除非轮换不用动）
- CLI 现状（2026-10-23 更新）：**Cloudflare 操作一律用 `cf` CLI（npm 全局 `cf`，OAuth 已登录），wrangler 全局与 `bunx wrangler` 均弃用**。部署走 `cf deploy --prebuilt`（Build Output Specification，由 `scripts/build-cf-output.mjs` 生成，非 wrangler 配置）；`wrangler.local.jsonc` 仍是绑定真相源（D1/KV id、env vars），改绑定要同步改 `build-cf-output.mjs` 的 `workerConfig.env`
- 旧 wrangler 流程（`bunx wrangler deploy --config wrangler.local.jsonc --minify`）已弃用存档，勿直接跑

## 免费计划 CPU 适配（2026-10-23）

Workers 免费计划 CPU 上限 10ms/请求（runtime 弹性实测 ~2s 超限即 `exceededCpu` → 客户端 524/503）。适配措施：

- **轻路由旁路**（`src/server/cloudflare/light-routes.ts`）：`GET /api/provider-preferences`、`GET /api/runtime-tokens` 纯 D1 读，不建全量 app（不 parse 44MB catalog），冷 isolate 2–81ms CPU。marketplace enabled 时自动回落全量 app（语义含 snapshot 过滤）
- **lazy catalog**（`src/server/cloudflare/catalog-assets.ts` `createLazyCatalog`）：catalog 物化推迟到首个碰它的请求；轻端点永不触发
- **MCP/Scalar eager import 移除**：`/mcp` `/docs` 首请求再 import（省 ~170ms 冷启动 CPU）
- **预构建 search index**：`scripts/build-cf-output.mjs` 生成 MiniSearch `toJSON()` 进 assets，运行时 `loadJSON`（~减半）替代冷启动 `addAll`
- **残余风险**：碰 catalog 的端点（`/api/providers`、`/v1/actions/search`、执行）冷 isolate 首请求 ~1.5–2s CPU，贴弹性上限，偶发 503/超时（热后毫秒级）。免费计划内无解——per-chunk 点查物化可再砍 90%，但需 Proxy 化 `CatalogStore`（深改上游接口，暂不做）。彻底解 = Workers Paid（$5/月，CPU 30s）

## Token（真实值见 gitignored stack.override.yml）

- `OOMOL_CONNECT_ADMIN_TOKEN` — Web Console / admin API / docs
- `OOMOL_CONNECT_RUNTIME_TOKEN` — `/v1` API 与 `/mcp` 的 Bearer token（agent 调用用这个）
- `OOMOL_CONNECT_ENCRYPTION_KEY` — 凭据落盘加密（丢失后已存凭据不可恢复，勿改）

## 使用

- Console：`https://connector.r9zbjcb.dpdns.org`（登录用 admin token）
- MCP：`https://connector.r9zbjcb.dpdns.org/mcp`（Header `Authorization: Bearer <runtime token>`）
- OpenAPI：`/openapi.json`、`/docs`
- OAuth provider（GitHub/Google 等）需先在 Console 配各 provider 的 OAuth client credentials 才能连账号

## oo CLI（本机 agent 接入）

已安装 `~/.local/bin/oo`，当前 login 到 **CF 副本**（存于 `~/Library/Application Support/oo/connector.toml`）。

```bash
oo connector login https://connector-cf.r9zbjcb.dpdns.org --token <runtime token>   # 切回 Docker: 换成 connector.r9zbjcb.dpdns.org
oo connector search "send an email"          # 语义搜 Action
oo connector schema hackernews.get_top_stories
oo connector run hackernews --action get_top_stories --data '{}'
oo connector apps github                     # 查已连账号
```

## 冒烟

```bash
curl -s -X POST https://connector.r9zbjcb.dpdns.org/v1/actions/hackernews.get_top_stories \
  -H 'content-type: application/json' \
  -H "authorization: Bearer <runtime token>" -d '{"input":{}}'
```


## 注意

- 冷启动 ~90s（1465 providers catalog + SQLite 迁移），healthcheck `start_period: 120s`
- 首次启动曾遇 NFS(s3-data) bind mount SQLite 报 `ERR_SQLITE_ERROR errcode:14`，故按实际惯例用本地 `./data`
