# 1Panel AI Gateway

1Panel AI 网关（LiteLLM 替代）：统一 OpenAI/Anthropic 协议接入、账号池调度、智能路由、用量统计。


## Quick Start

```bash
cd ai-gateway
docker compose up -d
```

- UI: http://localhost:4001/admin ；OpenAI 兼容 Base URL: `http://localhost:4001/v1`
- 健康检查: `curl http://127.0.0.1:4001/health/ready`
- 登录: `admin` / 见 `docker-compose.yml` 的 `AI_GATEWAY_INITIAL_ADMIN_PASSWORD`
- 消费方 key：每人独立 key，见 Gateway 控制台 `console/api-keys`

## 模型路由（替代 litellm）

- 上游 `9router`（远端）：组 `9router-chat`（auto + lingzhi/* 22 个 + deepseek 别名）、
  组 `9router-emb`（lingzhi/text-embedding-3-small，1536d）
- 上游 `omniroute`（本地 20129）：组 `omniroute-chat`（auto/best-fast、auto/best-coding、
  auto/best-reasoning、nemotron-3-super-120b）、组 `omniroute-emb`（openrouter/openai/
  text-embedding-3-large 3072d、text-embedding-3-small）。API key：omniroute api_keys 表 admin key。
  踩坑：网关建号时对 validationModel 做真实调用校验（小 max_tokens），reasoning 模型 5 token 全耗在
  reasoning 上 content 为 null 必失败——先只建能过校验的非 reasoning 模型（nemotron），再停机直改
  SQLite 补 `upstream_account_models`；omniroute `auto/*` combo 命中前会串 44+ 次 fallback，
  网关 requestTimeoutSeconds=120 可能不够。旧合并组 `chat`(id2)/`embedding`(id1) 保留未删。
  注意：compose 重建容器会把 admin 密码重置回 `AI_GATEWAY_INITIAL_ADMIN_PASSWORD`（无 e 版本）。
  深检（2026-09-15）：omniroute 870 模型里实际可用仅 14 个（aug/* 缺 CLI、volcengine/qwen 无凭据、
  stepfun/kc 402、felo 401、openrouter claude/gpt 403 付费墙、deepseek-web 坏、ms/GLM/Hy3/V4-Pro 空
  响应），已全挂进 omniroute-chat。免费通道（modelscope/openrouter free）有内部限流，高频探测会触发
  模型级 cooldown（约 7 分钟自愈），gateway 侧账号也会联动标 cooldown/unavailable——需停机改 DB 或
  /enable 清除（v1.0.0 cooldown_until 过期不自动恢复，疑似 bug）。
- embeddings 已走 gateway（2026-09-04 修复）：设置 → 向量服务绑定 `9router-emb3`（protocolType=embedding，
  服务地址须含协议完整路径 `https://9router.r9zbjcb.dpdns.org/v1/embeddings`，route 留空）。消费方走
  `ai.r9zbjcb.dpdns.org/v1/embeddings`（模型 `lingzhi/text-embedding-3-small`，1536 维）。
- 公网入口 `ai.r9zbjcb.dpdns.org` → 4001；`9router.r9zbjcb.dpdns.org` 2026-10-11 起改指 9router（见故障记录）
- litellm 已移除（2026-10-25，安全问题多次；此前 2026-09-04 停用）——目录与 ubuntu 数据已删，git history 可回滚

## 说明

- 数据持久化：`./data:/opt/ai-gateway`（SQLite 单机模式，DB 落 `./data/data/db/ai-gateway.db`）。

## 运行配置

- `config.yml` 挂载到 `/etc/ai-gateway/config.yml`（`:ro`），启动参数 `-config`（compose 已配 `entrypoint`+`command`）。
- 改后 `cd ai-gateway && docker compose up -d` 重建生效。未知键会启动失败（严格解析），可用键见 `config.yml` 头注释（server/security/database/elasticsearch）。
- env `AI_GATEWAY_*` 优先于配置文件；初始管理员凭证仍由 compose environment 注入。
- 镜像按 digest 锁定（v1.0.0）。升级：改 image tag，确认新版本 schema 未变再 `up -d`。

## 故障记录

- 2026-09-04：DB 损坏页（idx_call_logs_* 索引），`.recover` 重建，丢弃 call_logs 历史（备份在 `data/data/db-backup-corrupt/`）。症状：每分钟 `call log cleanup failed` 日志。

- 2026-09-04（二次）：DB 再次损坏（users/sessions/call_logs 索引 + smart_route_decision_logs 数据页）。
  `.recover` 三轮重建，call_logs 2302 行全保。教训：v1.0.0 SQLite 频发损坏，注意备份
  `data/data/db/ai-gateway.db`。
- 2026-09-19：DB 第 5 次损坏（api_keys/upstream_accounts 表 btree 坏页），容器每分钟
  `startup failed: build gateway snapshot: load API keys` 重启循环。修复：`.recover` 重建新库
  （call_logs 12.9 万行全保），api_keys 8 行 + upstream_accounts 4 行从
  `ai-gateway.db.corrupt-20260915-0840` 回填（`.dump` 只取 INSERT 行；损坏库的 `?mode=ro` URI
  打不开时先复制出来再读）。坏库存为 `ai-gateway.db.corrupt-20260919`。
  注意：`count(*)` 走索引仍返回行数，不代表数据可读——判断可读性要用 `.dump` 或 `SELECT *`。
  - 2026-09-28：9router 上游模型大量更新，停容器直接改 SQLite 同步（admin API 更新必触发
  HTTP 实机验证，9router 现拒绝小 max_tokens 验证请求，auto/deepseek-v4-flash/kimi-k2.7-code
  均失败 400/500）。account 1 25→35 条（删 gpt-5.4/5.4-mini/[REDACTED]/kimi-k2.6，增
  claude-opus-5、gpt-6-astra/luna/sol、kimi-k3、glm-5.3、deepseek-v4.1-flash、qwen3.8-max、
  codex-auto-review、GLM-5.3-flash-local、af/* 3 个及别名 deepseek-v4.1-flash；跳过 gpt-image-*
  图像模型与 lingzhi3/* 重复渠道）；account 5 增 text-embedding-3-large；组 1/2/3/5 成员同步。
  备份 `ai-gateway.db.bak-20260928-modelsync`。验证：kimi-k3 chat 与 embedding-large(3072d)
  经网关实测通过。live 模型清单可用 `~/.zshenv` 的 `OMP_ROUTER_KEY` + browser UA 调
  `https://9router.r9zbjcb.dpdns.org/v1/models` 获取。
- 2026-09-04：向量服务配置踩坑——向量账号 `protocol_type` 必须 `embedding`（与 chat 账号并存，不能把
  chat 账号改成 embedding，否则 chat 全线 model_not_found）；`service_base_url` 必须含协议完整路径且
  UI 建号时 route 留空；DB 裸 INSERT 的账号网关运行时不认（凭据/健康态），必须走 UI 创建。
    - 2026-10-11：远端 9Router 机器离线，公网 `9router.*` 502（原指 HA 隧道 `9f04d22f-…`，备用 connector
      cloudflared-ha-b 无本地 9router 容器）。已把 `9router.*` DNS 切到 swarm 隧道 `100f2fe4-…`，ingress →
      9router 20131（连 9router.com cloud，见 `cloudflared/config.yml`）。`/login` 恢复；但 9router
      自有 key 体系：OMP_ROUTER_KEY 及网关 embeddings 上游（`9router.../v1/embeddings`，远端机器签发）均 401，
      需登录 9router 面板重发 key 并更新网关 9router-emb3 绑定后恢复；9router-chat 组上游同理。
      回滚：DNS CNAME 改回 `9f04d22f-….cfargotunnel.com` 并删 `cloudflared/config.yml` 对应 ingress。

## 说明

- 管理 API 带 CSRF：登录后用 cookie `ai_gateway_csrf` 回填 `X-CSRF-Token` 头。
- 改账号/模型配置若 HTTP 校验（validation model 5-token 超限）反复失败，可停容器后直接改 SQLite
  （`upstream_account_models` / `upstream_account_protocols` / `model_groups` + `model_group_members` + `user_group_model_groups`）。
- 数据持久化：`./data:/opt/ai-gateway`（SQLite 单机模式，DB 落 `./data/data/db/ai-gateway.db`）。
  未挂 `s3-data/apps/`（NFS）：OrbStack 容器对 NFS root 写入被拒（Operation not permitted），本机实测。
