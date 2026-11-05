#!/usr/bin/env node
// memos-plugin 进化批量驱动器：多任务循环，多技能 trial，推动晋升与 L2/L3 演化
// 用法: node evolve-loop.mjs [轮数, 默认 3]
import { spawn } from "node:child_process";

const ROUNDS = parseInt(process.argv[2] || "3", 10);

const bridge = spawn("docker", [
  "exec", "-i", "memos-plugin", "sh", "-c",
  `cd /app/node_modules/@memtensor/memos-local-plugin && export MEMOS_HOME=/app/data MEMOS_CONFIG_FILE=/app/data/config.yaml && exec node /app/node_modules/tsx/dist/cli.mjs bridge.cts --agent=openclaw --no-viewer`,
], { stdio: ["pipe", "pipe", "ignore"] });

let buf = "";
const pending = new Map();
bridge.stdout.on("data", (d) => {
  buf += d.toString();
  let idx;
  while ((idx = buf.indexOf("\n")) >= 0) {
    const line = buf.slice(0, idx); buf = buf.slice(idx + 1);
    if (!line.startsWith("{")) continue;
    try {
      const msg = JSON.parse(line);
      if (msg.id && pending.has(msg.id)) { pending.get(msg.id)(msg); pending.delete(msg.id); }
    } catch { /* partial */ }
  }
});
let seq = 0;
function rpc(method, params, timeoutMs = 300_000) {
  const id = ++seq;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => { pending.delete(id); reject(new Error(`${method} timeout`)); }, timeoutMs);
    pending.set(id, (msg) => { clearTimeout(timer); msg.error ? reject(new Error(`${method}: ${msg.error.message}`)) : resolve(msg.result); });
    bridge.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
  });
}
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

// 任务剧本：每轮轮换，覆盖不同技能族 + 新任务类型
const TASKS = [
  { skill: "check_container_health_skip_rest",
    user: "检查 {SVC} 容器健康状态，需要时重启",
    assistant: "{SVC} 容器 healthy，按技能流程跳过重启。",
    tools: (svc) => [{ name: "docker_inspect", input: { container: svc }, output: `{{"State":{{"Health":{{"Status":"healthy"}}}}}}` }],
    svcs: ["nginx", "postgres", "memcached", "redis", "mongo", "rabbitmq", "kafka", "grafana"] },
  { skill: "login_api_test_design",
    user: "给{API}接口设计测试用例",
    assistant: "等价类划分+边界值分析：输入域切分、非法值、边界点覆盖，共 {N} 条用例。",
    tools: (svc) => [{ name: "test_case_gen", input: { api: svc }, output: "cases generated" }],
    svcs: ["/login", "/register", "/search", "/upload", "/reset-password", "/checkout", "/signup", "/otp"] },
  { skill: "store_deployment_tooling_prefs",
    user: "记录偏好：{SVC}",
    assistant: "已记录你的偏好并持久化。",
    tools: (svc) => [{ name: "memory_store", input: { key: svc }, output: "stored" }],
    svcs: ["CI 用 GitHub Actions", "镜像仓库用 ghcr", "监控用 uptime-kuma", "通知用 gotify", "数据库用 postgres", "缓存用 redis", "消息队列用 kafka", "网关用 nginx"] },
];

try {
  const session = await rpc("session.open", { agent: "openclaw" }, 60_000);
  const sessionId = session.sessionId;
  console.log("session:", sessionId);

  for (let r = 0; r < ROUNDS; r++) {
    for (const T of TASKS) {
      const svc = T.svcs[(r * TASKS.length + TASKS.indexOf(T)) % T.svcs.length];
      const user = T.user.replace("{SVC}", svc).replace("{API}", svc).replace("{N}", String(8 + r * 2));
      const assistant = T.assistant.replace("{SVC}", svc).replace("{N}", String(8 + r * 2));

      const packet = await rpc("turn.start", { agent: "openclaw", sessionId, userText: user }, 300_000);
      const ep = packet?.query?.episodeId;
      await rpc("skill.get", { id: T.skill, recordUse: true, recordTrial: true, sessionId }, 60_000);
      await sleep(500);
      await rpc("turn.end", { agent: "openclaw", sessionId, agentText: assistant, toolCalls: T.tools(svc) }, 180_000);
      await sleep(1500);
      await rpc("episode.close", { episodeId: ep }, 600_000);
      console.log(`round ${r + 1} [${T.skill}] ${svc} — episode ${ep} closed`);
      await sleep(3000);
    }
  }
  console.log("evolution loop complete, waiting for final lifecycle pass…");
  await sleep(60000);
  process.exit(0);
} catch (e) {
  console.error("FAIL:", e.message);
  process.exit(1);
}
