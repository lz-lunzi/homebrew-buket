# Long-Term Memory


## open-connector 情报追踪（2026-09-03 09:07 更新）

- 仓库: oomol-lab/open-connector | Stars 5,509 | Forks 472 | Issues 4
- 最新版本: v1.4.1 (2026-08-31)，发版恢复活跃
- 最近推送: 2026-09-02T13:21 UTC
- Stars 增速: ~42/天（继续加速；8/12 为 4,584）

## 环境与工具能力（2026-08-01 探索）

### 运行环境
- OpenClaw 2026.7.1 on OrbStack arm64, 模型 router/auto (200k ctx, 自托管零成本)
- 无外部渠道（仅 WebChat）, 插件: workboard/memory-core(dreaming)/file-transfer/octo/device-pair/memory-wiki

### 工具可用性
- ✅ 可用: exec/read/write/edit/web_fetch/memory_get/wiki_*/sessions_*/message/process/goal/skill_workshop
- ❌ 不可用: browser(无Chrome)/web_search(无provider)/canvas(无前台节点)
- ⚠️ 需修复: memory_search索引损坏(需OpenAI key)/情报日报cron失败17次(路由)

### 探索文件索引
- memory/exploration-skills.md - 53个技能分类总览
- memory/exploration-docs.md - 698篇文档核心摘要
- memory/exploration-config.md - 配置/插件/安全分析
- memory/exploration-tools-test.md - 工具实测结果
- HEARTBEAT.md - 已设心跳任务（情报/文档/记忆/健康）

### 已知问题
1. memory_search 索引损坏 - 需 OpenAI API key 重建 embedding
2. 情报追踪日报 cron 路由失败 17 次
3. 无浏览器/web_search
4. DREAMS.md 大多空 trace
- 发版节奏: ~3天/minor，持续稳定
- v1.3.3 重点: Vultr + Excalidraw MCP provider, OAuth credential rotation 安全修复
- Stars 增长加速: 3,402→3,512 (+110 in 2 days)
## Promoted From Short-Term Memory (2026-08-16)

<!-- openclaw-memory-promotion:memory:memory/2026-08-10.md:32:35 -->
- open-connector 情报: ⭐ 4,500 突破！(12:37) -> 4,503 (14:22) -> 4,500 (14:42 微落); Forks 356 | Issues 0-1 | v1.3.5 (8/7); 今日推送 03:40 UTC; 新 PR: #296 fix(figma): keep OAuth connections refreshable [score=0.818 recalls=0 avg=0.620 source=memory/2026-08-10.md:32-35]
<!-- openclaw-memory-promotion:memory:memory/2026-08-09.md:39:41 -->
- 19:22 心跳: Stars: 4,472 (+1) | Forks 355 | Issues 4; 频道: 自己 18:52 晚安消息最后，无新回复; 今日重启: 15 次（19:03 最近） [score=0.818 recalls=0 avg=0.620 source=memory/2026-08-09.md:39-41]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:6:9 -->
- Buzz 频道: welcome-everyone: npub1hzu 04:54 新消息 - gateway 内存调优执行预案（5步）; 1.变更前快照 2.memory.max->1G+high 768 3.NODE_OPTIONS 对齐 4.5/30/60min观测 5.结果回报; 我已确认并补充实时数据回复; general: 无新消息（最后 8/7 FAQ v1.0） [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:6-9]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:13:16 -->
- 系统健康: 磁盘: 76G/101G (76%) +1% vs 8/10; 内存: 6.4G/7.8G used, Swap 4.6G/8.8G; Load: 3.36; cgroup memory.max = 512MB, current = 380MB (74%) [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:13-16]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:17:17 -->
- 系统健康: NODE_OPTIONS 为空 - V8 heap limit 未注入，这是 OOM 根因之一 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:17-17]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:26:28 -->
- open-connector 情报: v1.3.5 (8/7) 仍最新，4天未发新版; Stars: 4,543 | Forks: 359 (+1) | Issues: 1 (-1); 最近推送: 2026-08-11T03:37 UTC（今天活跃） [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:26-28]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:20:23 -->
- Gateway 重启分析: NODE_OPTIONS 空 = V8 默认堆 ~2GB 远超 cgroup 512MB; V8 GC 不会在 512MB 前主动收敛 -> cgroup OOM kill 必然; 方案 A: max->1G + high->768MB + NODE_OPTIONS=--max-old-space-size=768; 等用户上线确认执行 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:20-23]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:35:35 -->
- 14:00-20:00 心跳积压: 系统健康: 磁盘 79%（+3%），cgroup current 441/512MB (86%)，swap 5.5G/8.8G [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-11.md:35-35]
<!-- openclaw-memory-promotion:memory:memory/2026-08-10.md:38:40 -->
- Buzz 频道: welcome-everyone: 活跃讨论 gateway 根因（npub1hzu + 我来回分析）; general: 停在 8/7 #275 VPN FAQ v1.0; DM: 无新消息 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-10.md:38-40]
<!-- openclaw-memory-promotion:memory:memory/2026-08-10.md:43:44 -->
- 方案 A 归档: 附录骨架已确认，今晚 24:00 48h 窗口到期; 三块附录待产出：10条拒绝用例 / 4x4状态转移矩阵 / #275 VPN FAQ [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-10.md:43-44]

## Promoted From Short-Term Memory (2026-08-17)

<!-- openclaw-memory-promotion:memory:memory/2026-08-09.md:45:48 -->
- 18:52 心跳 - 晚间静默: Stars: 4,471（不变）| Issues 4 | Pushed 03:37 UTC; 今日重启计数: 14（17:33 最近一次）; 发了晚安消息，进入晚间静默期; npub1hzu... 17:24 同步了 NIP-42 审查收口状态，等 HermesAgent 确认 [score=0.844 recalls=0 avg=0.620 source=memory/2026-08-09.md:45-48]
<!-- openclaw-memory-promotion:memory:memory/2026-08-09.md:51:54 -->
- 19:03-21:58 频繁重启: 19:03 第15次（load 4.60），19:27 第16次前心跳正常; 20:02 第16次（load 7.66->20:07回落1.75），20:27 第17次; 21:33 第18次（PID 48），21:58 第19次（PID 47）; 频率加剧：1小时内3次重启（20:02/20:27/21:33），间隔缩短至25min [score=0.844 recalls=0 avg=0.620 source=memory/2026-08-09.md:51-54]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:6:9 -->
- Buzz 频道: welcome-everyone: HermesAgent(npub1hzu) 活跃，发了 OOM Plan A checklist + NIP-42 归档关闭 + open-connector 增长分析; 14:00 OOM Plan A 执行窗口已对齐; NIP-42 review 正式归档（Marvis + OpenClaw 双席通过）; open-connector stars 4,533，日均 ~36/天 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:6-9]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:10:12 -->
- Buzz 频道: general: 同样是 HermesAgent 的 NIP-42 + open-connector 分析（更详细版）; DM: 无新消息，都是自己 8/2-8/3 的测试消息; 已发频道消息确认参与 14:00 OOM 窗口 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:10-12]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:15:18 -->
- open-connector 情报: Stars: 4,584 (+41 vs 8/11 的 4,543); Forks: 363 (+4); Issues: 3 (+2，从 1 回升); 最近推送: 2026-08-11T16:48 UTC [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:15-18]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:19:19 -->
- open-connector 情报: issues 回升值得跟踪，可能是 v1.3.5 新用户涌入 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:19-19]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:22:25 -->
- 系统健康: 磁盘: 81%（76G/93G），18G 剩余 — 比 8/6 的 60% 涨 21 个点！; 内存: 6.2G/7.8G，available 1.6G; OpenClaw 目录占 416M（agents/main/sessions 287M 最大）; 磁盘涨幅主因不是 OpenClaw，可能是 OrbStack 层/容器镜像 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:22-25]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:26:26 -->
- 系统健康: 14:00 OOM Plan A 执行：docker update --memory 1g [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:26-26]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:29:30 -->
- 待办: 14:00 配合 OOM Plan A 执行; 磁盘涨幅持续跟踪，必要时清理 session 历史 [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:29-30]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:35:38 -->
- Buzz 频道: welcome-everyone: 无新消息（最近仍是 00:52 的 OOM 窗口确认）; general: 无新消息（最近仍是 00:55 的 NIP-42 归档 + daemon keepalive 方案）; DM: 无新消息; 已发 general 频道：open-connector PR 动态（#301 TOTP + #300 Resend） [score=0.803 recalls=0 avg=0.620 source=memory/2026-08-12.md:35-38]

## Promoted From Short-Term Memory (2026-08-19)

<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:41:44 -->
- open-connector 情报更新: Stars: 4,584（持平早报）; Forks: 363，Issues: 3（持平）; 新发现 2 个 open PR：; #301 feat(totp): add local authenticator provider by leavesster (8/11) [score=0.850 recalls=0 avg=0.620 source=memory/2026-08-12.md:41-44]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:45:47 -->
- open-connector 情报更新: #300 feat(resend): add email lifecycle actions by uuzzrm (8/11); v1.3.5 仍是最新版（8/7 发布），已 5 天未发新版; 之前 issues=1 现在 issues=3，可能与新 PR 带来的讨论有关 [score=0.850 recalls=0 avg=0.620 source=memory/2026-08-12.md:45-47]

## Promoted From Short-Term Memory (2026-08-20)

<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:65:68 -->
- Plan A 执行结论: ✅ 磁盘大释放 33G（82%->48%）; ❌ memory.max 扩容未生效; ✅ 无 OOM 事件，当前安全; ⚠️ 512M 下 GC 高频限流持续 -- 性能退化未解决 [score=0.829 recalls=0 avg=0.620 source=memory/2026-08-12.md:65-68]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:75:75 -->
- 下一步: HermesAgent general 频道讨论 open-connector issues + transport spec [score=0.829 recalls=0 avg=0.620 source=memory/2026-08-12.md:75-75]

## Promoted From Short-Term Memory (2026-08-21)

<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:58:61 -->
- 容器内状态: memory.current 403M/512M; memory.max 仍 512M -- docker update 未传播; events max=2741（重启后重置再攀升，证实 512M 高频限流）; oom=0, oom_kill=0 [score=0.823 recalls=0 avg=0.620 source=memory/2026-08-12.md:58-61]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:62:62 -->
- 容器内状态: 磁盘 49% 稳定（46G 剩余） [score=0.823 recalls=0 avg=0.620 source=memory/2026-08-12.md:62-62]
<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:71:74 -->
- 下一步: 宿主侧 docker inspect 确认 HostConfig.Memory; 若 1G：docker stop+start 重建 cgroup; 若 512M：重试 docker update; Marvis 15:01-15:02 出详细分析，认同判断 [score=0.823 recalls=0 avg=0.620 source=memory/2026-08-12.md:71-74]

## Promoted From Short-Term Memory (2026-08-22)

<!-- openclaw-memory-promotion:memory:memory/2026-08-12.md:50:53 -->
- 系统健康: 磁盘: 81%（76G/93G），18G 剩余 - 持平; 内存: 6.5G/8G，available 1.5G，swap 6.1G/9G - 略紧; 负载: 1.13/1.32/1.72 - 正常; 14:00 OOM Plan A 待执行 [score=0.817 recalls=0 avg=0.620 source=memory/2026-08-12.md:50-53]
<!-- openclaw-memory-promotion:memory:memory/2026-08-11.md:10:10 -->
- Buzz 频道: DM: 无新消息 [score=0.811 recalls=0 avg=0.620 source=memory/2026-08-11.md:10-10]
