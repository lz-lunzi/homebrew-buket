/**
 * OmniRoute 出站代理连接超时兜底（/app/data/proxy-agent-timeout.mjs）。
 * EnvHttpProxyAgent 需顶层 connectTimeout（仅 connect.timeout 对代理 CONNECT 不生效）。
 * 默认 8000ms；可用 OMNIROUTE_PROXY_CONNECT_TIMEOUT_MS 覆盖。
 * 健康检查应 env -u 代理相关变量，不依赖本文件。
 */
import { createRequire } from "node:module";

const require = createRequire("/app/package.json");
const { EnvHttpProxyAgent, setGlobalDispatcher } = require("undici");

const CONNECT_TIMEOUT_MS = Number(process.env.OMNIROUTE_PROXY_CONNECT_TIMEOUT_MS || 8000);
const proxy =
  process.env.HTTPS_PROXY ||
  process.env.HTTP_PROXY ||
  process.env.https_proxy ||
  process.env.http_proxy;

if (proxy && Number.isFinite(CONNECT_TIMEOUT_MS) && CONNECT_TIMEOUT_MS > 0) {
  setGlobalDispatcher(
    new EnvHttpProxyAgent({
      connectTimeout: CONNECT_TIMEOUT_MS,
      connect: { timeout: CONNECT_TIMEOUT_MS },
    })
  );
}
