# Magpie 每周自动升级（ubuntu-home）

对齐官方 Stable 语义的 **best-effort** 周更：在 **实际跑 Magpie 的节点 ubuntu-home** 上 `docker pull` + `docker service update`，禁止经 Mac/OrbStack save/load。

## 版本策略

| CHANNEL | 行为 |
|---------|------|
| `stable-like`（默认） | 查 GitHub [`yetone/magpie-releases`](https://github.com/yetone/magpie-releases/releases)，取 **已发布 ≥3 天** 的最新 tag 作为候选；**永不降级**（候选 patch ≤ 当前运行 patch 则跳过）。若候选更新，在本机 `docker pull ghcr.nju.edu.cn/yetone/magpie:latest`，再读镜像内 `/magpie --version`；仅当新版本 > 当前才 `docker service update --force`。 |
| `urgent` | 忽略 3 天门槛；pull `:latest`，若版本 > 当前则升级。 |

**限制（务必知悉）**

- Docker 镜像仓库（`ghcr.nju.edu.cn` / `ghcr.io`）**没有可用的版本 tag**，实际只能拉 `:latest`。因此 pull 结果可能 **新于**「≥3 天」候选（只能尽力贴近 Stable）。
- 官方 `https://usemagpie.ai/api/latest?channel=stable` 当前常 **落后于** 现网（例如曾返回 `v0.1.1327`，而容器已是 `v0.1.1840`），**不要**把它当钉版。
- 若 pull 后版本仍 ≤ 当前：记为镜像源滞后，脚本 **exit 1**（便于告警），不降级。
- Magpie 发版极密时，「≥3 天」候选可能仍 **低于** 现网版本 → stable-like 会 SKIP（不降级）；真要追上用 `CHANNEL=urgent`。

## 定时（Asia/Shanghai）

装在 **ubuntu-home** 用户 `liu` 的 crontab（与既有 `magpie-oauth-tunnels` 并存）：

```cron
0 12 * * 1 /home/liu/bin/magpie-upgrade-weekly.sh >>/home/liu/.config/magpie-upgrade/upgrade.log 2>&1
```

每周一 **12:00**（节点 `timedatectl` 已是 Asia/Shanghai；放在工作时间便于及时感知）。

安装：

```bash
# 在 Mac Mini 仓库目录执行（会 ssh 到 ubuntu-home）
./magpie/install-upgrade-cron.sh
```

## 手动跑

在 **ubuntu-home** 上：

```bash
# 默认 stable-like；只打印计划不 pull
DRY_RUN=1 /home/liu/bin/magpie-upgrade-weekly.sh

# 正式（stable-like）
/home/liu/bin/magpie-upgrade-weekly.sh

# 紧急：忽略 3 天门槛
CHANNEL=urgent /home/liu/bin/magpie-upgrade-weekly.sh
```

也可从 Mac：`ssh liu@ubuntu-home 'DRY_RUN=1 /home/liu/bin/magpie-upgrade-weekly.sh'`。

## 暂停

```bash
mkdir -p /home/liu/.config/magpie-upgrade
touch /home/liu/.config/magpie-upgrade/PAUSE   # 有此文件则整次 skip
rm -f /home/liu/.config/magpie-upgrade/PAUSE   # 恢复
```

## 日志

- 自动：`/home/liu/.config/magpie-upgrade/upgrade.log`
- 脚本状态目录：`/home/liu/.config/magpie-upgrade/`

失败时看该 log；`exit 1` 常见原因：GitHub API/代理失败、`docker pull` 失败、镜像源仍旧于现网。
- 查候选版本优先 GitHub API；遇 403/限额会回退解析 `github.com/.../releases` HTML 页。

## 相关文件

- 仓库脚本：`magpie/upgrade-weekly.sh`（真相源）
- 节点副本：`/home/liu/bin/magpie-upgrade-weekly.sh`（cron 调用；由 install 脚本同步）
- 栈：`magpie/stack.yml`（镜像保持 `:latest`）
- 凭证层：`magpie/stack.override.yml`（**gitignored**；升级脚本不读取、不打印）

## 代理

脚本默认经 `http://100.86.160.17:7891` 访问 GitHub API（可用环境变量 `HTTPS_PROXY`/`HTTP_PROXY` 覆盖）。`docker pull` 走节点本机 daemon/镜像源配置。
