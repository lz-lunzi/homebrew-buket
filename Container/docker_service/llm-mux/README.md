# llm-mux（Mux）

nghyane/llm-mux，CLIProxyAPI 的 refactor（Go），订阅转 API 网关。镜像 `nghyane/llm-mux:latest`，仅环回。

- API：`http://127.0.0.1:8319/v1`（容器内 8317；宿主 8317/8318 被占）
- 配置/数据：`./data` → `/root/.config/llm-mux`
- OAuth 登录需回调端口，当前未映射（回调端口已被 cliproxyapi 占用）；需要登录订阅时临时停 cliproxyapi 或改映射
