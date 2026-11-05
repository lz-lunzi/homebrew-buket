# 情报追踪执行框架

> 每日 09:00 (Asia/Shanghai) 由 cron job 触发，worker 读取本文档执行。

---

## 调度规则

### 日期判断

| 条件 | 行为 |
|------|------|
| 周一 | 全量执行，所有赛道 |
| 周五 | 全量执行 + 周报汇总 |
| 其他工作日 | 按赛道轮询（每次 2-3 个赛道） |
| 周末 | 仅监控告警类（无新品发布窗口，减少噪音） |

### 优先级排序（同批次内）

1. **有 UI/Dashboard 的产品**（可视化操作）→ 优先执行
2. **纯框架 / 库 / SDK** → 押后执行
3. **竞品对比 / 情报汇总** → 最后执行

---

## 赛道 × 模块清单

### A. Agent 指挥中心

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块2 | 跨主机分布式多 Agent 编排平台（如 OpenClaw） | 🔴 高 | GitHub Releases、官方博客、discord/forum |
| 模块2-dash | Dashboard 变更监控 | 🔴 高 | GitHub releases、CHANGELOG、screenshot diff |

### B. Code Agent

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块8 | 编码类 Agent（Claude Code / OpenClaw / Kilo Code / Cursor Agent 等） | 🔴 高 | GitHub、官方博客、Hacker News、Twitter/X |
| 模块8-bench | 基准测试 / 评测更新 | 🟡 中 | SWE-bench、HumanEval、官方 benchmark 发布 |

### C. 通用 Agent

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块9 | 不限编码的通用 Agent 平台 | 🔴 高 | Product Hunt、官方公告、Crunchbase |
| 模块9-api | API / SDK 变更 | 🟡 中 | GitHub、API docs changelog |

### D. Agent 协作平台

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块10 | 多 Agent 协作 / 编排 / 治理 | 🔴 高 | GitHub、官方博客 |
| 模块10-team | 团队协作嵌入型 Agent | 🔴 高 | 同上 |

### E. 协作性研发智能体

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块10-eng | 嵌入团队的研发 Agent（CodeM / Claude Tag 等） | 🔴 高 | 同上 |
| 模块10-eng-activity | 代码提交、PR 活跃度 | 🟡 中 | GitHub API |

### F. 记忆操作系统

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块11 | Agent 记忆系统（Mem0 / Letta / Zep / OpenMemory 等） | 🟡 中 | GitHub、官方 blog、产品更新 |
| 模块11-perf | 性能 / 成本指标 | 🟡 中 | 官方 benchmark、社区评测 |

### G. Dream Cycle

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块12 | Agent 夜间自我改进 / 记忆固化 / 技能进化循环 | 🟡 中 | 论文（arXiv）、GitHub issues、社区讨论 |
| 模块12-papers | 相关论文追踪 | 🟡 中 | arXiv、Semantic Scholar |

### H. YC 生态

| 模块 | 说明 | 可视化优先级 | 数据源 |
|------|------|------------|--------|
| 模块5 | YC 投资的 AI / Agent 创业项目 | 🔴 高 | YC 官方博客、Twitter/X、Crunchbase |
| 模块5-launch | 新品 / 融资动态 | 🔴 高 | YC Launch、Product Hunt |

---

## 数据源模块

| 数据源 | 类型 | 更新频率 | 用途 |
|--------|------|----------|------|
| GitHub Releases / CHANGELOG | RSS-类 | 实时 | 版本追踪 |
| GitHub API (commits/PRs) | API | 每小时 | 活跃度监控 |
| Hacker News | RSS | 实时 | 社区热度 |
| Twitter/X | API | 实时 | 产品动态 |
| YC Blog | RSS | 不定期 | 投资动态 |
| arXiv | RSS | 工作日 | 论文追踪 |
| Product Hunt | RSS | 每日 | 新品发布 |
| Crunchbase | API | 不定期 | 融资情报 |

---

## 执行流程（worker 参考）

```
1. 读取本文档
2. 判断运行日类型（周一/周五/工作日/周末）
3. 按优先级排序今日要执行的模块
4. 对每个模块：
   a. 从数据源拉取最新情报
   b. 生成结构化摘要
   c. 写入当日日志 memory/intel-YYYY-MM-DD.md
5. 周五额外：执行周报汇总，写入 memory/intel-weekly-YYYY-WXX.md
6. 结果写入当前会话（直接回复）
```

---

## 输出格式

每个模块输出：

```
### 模块X：名称
- 🆕 新增：...
- 🔄 变更：...
- ⚠️ 风险/注意：...
- 📊 数据点：...
```

最终汇总：

```
## 情报追踪日报 [日期] [星期X]
执行模块：A2, B8, D10, H5（共 N 个）
关键发现：...
行动建议：...
```

---

## 维护日志

| 日期 | 更新 |
|------|------|
| 2026-07-17 | 初始框架创建 |
