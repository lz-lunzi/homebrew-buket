# CLIProxyAPI

订阅账号（Gemini/Codex/Claude/Qwen 等）转 OpenAI/Anthropic 兼容 API。镜像 `eceasy/cli-proxy-api:latest`，仅环回。

- API：`http://127.0.0.1:8317/v1`，key：`[REDACTED]`（config.yaml `api-keys`）
- 管理面板：`http://127.0.0.1:8317/management.html`，secret-key 同上（config.yaml `remote-management.secret-key`）
- OAuth 回调端口（登录订阅账号用）：8085 / 1455 / 54545 / 51121 / 11451，均仅环回
- 数据：`auths/`（OAuth 凭据）、`logs/`、`config.yaml` bind mount

认证文件（auths）为空时无可用模型，登录后自动生成。文档：https://cliproxyapi.wirepdf.io/
