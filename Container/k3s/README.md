# k3s 服务清单

这里是 k3s 业务服务的维护位置。后续部署和修改只改这个目录，再由 Fleet 从 git 同步。

- `cluster-a/`：集群 A（Fleet `fleet-local/local`）
- `cluster-b/`：集群 B（Fleet `fleet-default` 中显示名为 cluster-b 的集群）

密钥不写进这些文件。已有 Secret 继续留在集群里，例如 postgres、redis、magpie、workbench 的密钥。redis 的 `redis-config` 含密码，不放进本目录。
