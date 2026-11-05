# memos-plugin

MemOS local-plugin（`@memtensor/memos-local-plugin`）云部署形态：记忆（L1 trace / L2 policy / L3 world model）+ 技能自动结晶，HTTP 服务化。

## 架构

- 容器：`bridge.cts --agent=openclaw --daemon`，纯 HTTP 守护（Node 20 + tsx）
- 数据：`./data/`（SQLite `memos.db` + `config.yaml` + 结晶技能）
- LLM/嵌入：LLM 走 ai-gateway（`host.docker.internal:4001/v1`，`lingzhi/deepseek-v4-flash`，同 openviking data/ov.conf）；embedding 本地（Xenova/all-MiniLM-L6-v2，HF 走 hf-mirror）
- 公网：`https://memos-plugin.r9zbjcb.dpdns.org`（cloudflared → 18799）
- 门禁：viewer 密码锁（`POST /api/v1/auth/login`，密码同 `.rules/rules.md` 默认凭证）；`/api/v1/health` 免鉴权

## 外部接入

```bash
BASE=https://memos-plugin.r9zbjcb.dpdns.org

# 登录拿 cookie
curl -c jar -X POST $BASE/api/v1/auth/login \
  -H 'Content-Type: application/json' \
  -d '{"password":"<密码>"}'

# 检索（三层：Skill → trace/episode → world model）
curl -b jar -X POST $BASE/api/v1/memory/search \
  -H 'Content-Type: application/json' \
  -d '{"query":"docker 部署偏好","limit":3}'

# 写记忆（一轮对话沉淀）
curl -b jar -X POST "$BASE/api/v1/diag/simulate-turn?allow=1" \
  -H 'Content-Type: application/json' \
  -d '{"user":"...","assistant":"..."}'

# 技能列表 / 详情
curl -b jar "$BASE/api/v1/skills"
curl -b jar "$BASE/api/v1/skills/get?id=<sk_...>"

# 实时事件流（SSE）
curl -b jar -N "$BASE/api/v1/events"
```

## 与 openviking 双向同步

`sync-ov-to-memos.sh`（cron 每 10 分钟）：

- **会话 → 记忆**：openviking `/api/v1/sessions` 新会话 → user/assistant 配对 → memos `simulate-turn` 沉淀
- **技能回流**：memos 结晶技能（`invocationGuide`）→ openviking `viking://agent/skills/<name>`（openviking 侧写入需 VLM，omniroute 上游挂时自动下轮重试）

状态文件：`/tmp/ov-memos-sync.state`（会话 mod_time）、`/tmp/.ovm_skill_<id>`（技能推送标记）。

## 与 tencentdb-agent-memory 双向同步

`sync-tdai-to-memos.sh`（cron 每 10 分钟）：

- **L0 对话 → 记忆**：docker exec 读 tdai `conversations/*.jsonl`，按 `sessionKey` 配对 user/assistant → memos `simulate-turn` 沉淀 + 关 episode（触发 reward → L2 → L3 → 技能结晶链）
- 只同步 L0 原始对话；tdai 侧 L1/L2/L3 是它自己 pipeline 的派生物，不重复喂
- 首跑只取近 24h（`/tmp/tdai-memos-sync.state` 存已处理最大 `recordedAt`）

`sync-memos-to-tdai.sh`（cron 每 10 分钟）：

- **policies/world_model → 场景块**：memos L2 策略与 L3 世界模型直写 tdai `scene_blocks/memos-<id>.md`（docker exec，API `scenario/ls` 即可见）
- **active 技能 → tdai skill API**：`/v3/skill/create`（frontmatter markdown，需 `team_id`+`agent_id`）；memos 归档 → tdai `skill/delete` 回收
- 幂等：state `/tmp/memos-tdai-sync.state` 按 `updated_at` 跳过未变更；技能只在首次推送（guide 演化不跟进 update）

## 运维

```bash
docker compose -f memos-plugin/docker-compose.yml up -d --build   # 重建
docker logs -f memos-plugin                                       # 日志
```

构建注意：`npm ci --ignore-scripts` 后必须 `npm rebuild better-sqlite3`（native 模块要 linux/arm64 编译）；Dockerfile 已固化。

升级注意（2026-10-08，v2.0.20）：

- `data/config.yaml` 需 `viewer.bindHost: 0.0.0.0`（2.0.20 起默认 127.0.0.1，漏配则宿主机/公网 502）
- 密码文件 `data/.auth.json` 缺失时 login 404 且 API 无鉴权放行，首启后必须调一次 `POST /api/v1/auth/setup`
- `algorithm.lightweightMemory.enabled` 已设 `false`（2026-10-09，完整自进化含 L2/L3/技能结晶）；注意该字段默认 `true`（仅低成本摘要）
- OV 侧 user key 失效时：`docker exec openviking ov admin regenerate-key default admin --seed <seed>` 后更新 `.secrets.env` OVKEY
