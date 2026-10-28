# Self-hosted Actions (ubuntu-home)

默认用 ubuntu-home 上的 self-hosted runner（不消耗 GitHub Free 分钟）。Job 带 `container: ubuntu:22.04`，工作在容器内，宿主机尽量保持干净。

## 切换到 GitHub-hosted 兜底（Free 2000 分钟）

仓库 Settings → Secrets and variables → Actions → Variables，设：

- `ACTIONS_RUNNER` = `hosted`

删掉该变量或改成别的值，就回到 self-hosted。

## 清理坏容器（在 ubuntu-home）

```bash
docker container prune -f
# 或更狠：
# docker system prune -af
```

Runner 目录在 `/mnt/ssd/actions-runners/homebrew-buket`。


Job containers: brew-related jobs use `ghcr.io/catthehacker/ubuntu:act-22.04` (has git); scoop/excavate use `mcr.microsoft.com/powershell:7.4-ubuntu-22.04`.
