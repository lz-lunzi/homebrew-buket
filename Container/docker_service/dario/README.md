# dario（dario-code）

开源 Claude Code 克隆 CLI（github.com/jkneen/dario-code，npm `dario-code`），与官方 Claude Code 97% 功能对齐。非 HTTP 服务，无端口。

- 用法：`docker exec -it dario dario`（进入容器交互），支持 `--print` / stream-json 无头模式
- 镜像：本地构建（node:22-alpine + npm 全局安装），非 Docker Hub 拉取
- 数据：`./data` → `/root/.dario`（如实际数据目录不同，按 `dario config` 输出调整挂载）；工作区 `./workspace`
- 认证：进入容器后 OAuth 登录或设 `ANTHROPIC_API_KEY`/`ANTHROPIC_BASE_URL`（可指向本机 omniroute/cliproxyapi 等网关）
