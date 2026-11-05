#!/usr/bin/env node
// memos-plugin trial 驱动 v2：全 RPC 串行，trial 挂在本 session 的 open episode 上
import { spawn } from "node:child_process";

const [SKILL, USER_T, ASSIST_T, TOOLS_JSON = "[]"] = process.argv.slice(2);
if (!SKILL || !USER_T) {
  console.error("usage: trial.mjs <skillName> <userText> <assistantText> [toolCallsJSON]");
  process.exit(1);
}

const bridge = spawn("docker", [
  "exec", "-i", "memos-plugin", "sh", "-c",
  `cd /app/node_modules/@memtensor/memos-local-plugin && export MEMOS_HOME=/app/data MEMOS_CONFIG_FILE=/app/data/config.yaml && exec node /app/node_modules/tsx/dist/cli.mjs bridge.cts --agent=openclaw --no-viewer`,
], { stdio: ["pipe", "pipe", "inherit"] });  // stderr 直通看日志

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
      if (msg.id && pending.has(msg.id)) {
        pending.get(msg.id)(msg);
        pending.delete(msg.id);
      }
    } catch { /* partial line */ }
  }
});

let seq = 0;
function rpc(method, params, timeoutMs = 180_000) {
  const id = ++seq;
  return new Promise((resolve, reject) => {
    const timer = setTimeout(() => { pending.delete(id); reject(new Error(`${method} timeout after ${timeoutMs}ms`)); }, timeoutMs);
    pending.set(id, (msg) => { clearTimeout(timer); msg.error ? reject(new Error(`${method}: ${msg.error.message}`)) : resolve(msg.result); });
    bridge.stdin.write(JSON.stringify({ jsonrpc: "2.0", id, method, params }) + "\n");
  });
}
const sleep = (ms) => new Promise(r => setTimeout(r, ms));

try {
  // 1. open session
  const so = await rpc("session.open", { agent: "openclaw" }, 60_000);
  const sessionId = so.sessionId;
  console.log("1. session:", sessionId);

  // 3. turn.start 检索（打开 episode）
  const packet = await rpc("turn.start", { agent: "openclaw", sessionId, userText: USER_T }, 300_000);
  const episodeId = packet?.query?.episodeId;
  console.log("3. turn.start hits:", packet?.hits?.length ?? 0, "episode:", episodeId);

  // 4. 挂 trial（episode 已 open，getOpenForSession 能命中）
  await rpc("skill.get", { id: SKILL, recordUse: true, recordTrial: true, sessionId }, 60_000);
  console.log("4. trial armed:", SKILL);

  // 5. turn.end（写 trace + toolCalls）
  await sleep(1000);
  await rpc("turn.end", { agent: "openclaw", sessionId, agentText: ASSIST_T, toolCalls: JSON.parse(TOOLS_JSON) }, 180_000);
  console.log("5. turn.end done");

  // 6. 关 episode → reward → trial resolve → 晋升检查
  await sleep(2000);
  await rpc("episode.close", { episodeId }, 600_000);
  console.log("6. episode closed — reward + trial resolution done");
  await sleep(90000);
  process.exit(0);
} catch (e) {
  console.error("FAIL:", e.message);
  process.exit(1);
}
