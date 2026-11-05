# cert.pem 丢失说明（2026-10-10 凭证事故）

cert.pem（`cloudflared tunnel login` 的 origin cert）在事故中丢失且从未入库。
- 容器运行**不需要**它（tunnel run 只用 credentials.json + config.yml）
- 仅 `cloudflared tunnel create/route dns` 等 CLI 管理命令需要
- 同类命令还有 `edge.sh <node> init|route|info`（edge tunnel 管理；`edge.sh sync` 不需要，缺 cert.pem 会直接报错退出）
- DNS 路由已改走 `cf` CLI（zone 权限），影响面≈0
- 如需恢复：运行 `cloudflared tunnel login`（浏览器授权）重新生成
