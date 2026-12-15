# k3s 服务清单

这里是 k3s 业务服务的维护位置。后续部署和修改只改这个目录，再由 Fleet 从 git 同步。

- `cluster-a/`：集群 A（Fleet `fleet-local/local`），由 git 维护。业务服务，以及手动安装的 JuiceFS CSI、NVIDIA device plugin，都在这里。
- `cluster-b/`：集群 B 的参考清单，不接入 Fleet；集群 B 单独维护

不放进 GitRepo 的平台组件：
- k3s 自带的 coredns、metrics-server、local-path、cloud controller，由 k3s 自己从 `/var/lib/rancher/k3s/server/manifests` 维护。
- Rancher、Fleet、cert-manager 是 Helm 安装的平台组件。Fleet 不管理 Rancher 和它自己。

密钥不写进这些文件。已有 Secret 继续留在集群里，例如 postgres、redis、magpie、workbench 的密钥。redis 的 `redis-config` 含密码，不放进本目录。

Fleet 拉取这个仓库走 GitHub 加速地址 `https://ghfast.top/https://github.com/lz-lunzi/homebrew-buket.git`，因为直连 `https://github.com` 会间歇超时。仓库内容仍以 GitHub 的 `main` 为准。
