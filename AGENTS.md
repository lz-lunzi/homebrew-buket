# AGENTS.md

Homebrew tap + Scoop bucket 合并仓库。CI 单文件 `ci.yml` 6 job（update/retire/parity/linux/scoop-ci/excavate）。安装：Scoop `scoop install mybucket/<app>`；Homebrew `brew tap lz-lunzi/homebrew-buket` + `brew install [--cask] <name>`。

## 回复
- 禁止非中文回复（代码/命令/路径/报错原文保持原样）。
- 禁止对能自主判断的事反复确认；仅不可逆/高风险操作先确认。

## 平台与目录（禁止错放）
- 禁止 Windows 包进 Homebrew、macOS/Linux 包进 Scoop。
- 禁止 formula 假设 x86_64 Mac（全 M 系 arm64 only）；Linux 暂不考虑 ARM。
- 禁止脚本乱放：统一放 `scripts/` 下——平台专属 Homebrew→`scripts/homebrew/`、Scoop→`scripts/scoop/`；共用工具与全局 shell 守卫（brew-tap-guard / git-push-guard / install-hooks 等）→`scripts/` 根目录。
- 禁止把 `Container/` 当本仓内容直接 `git add`（外部资产）；进 `Container/docker_service/` 前必读其 AGENTS.md，禁止放构建源码、本地 `docker build`、运行时数据、`:local` 镜像引用。

## 软件来源（禁止第二副本）
- 禁止 npm -g / pip --user / 手动二进制 / wrapper 等任何第二副本。
- 禁止在官方已覆盖本平台且是同一软件时用本 tap（必须裸名 `brew install <name>`）。
- 禁止把重名不同物当重复而删本 tap（保留全名 `lz-lunzi/buket/<name>`）；禁止在官方只收录部分平台时让缺失侧也用官方（缺失侧必须用本 tap，各侧各管）。
- 禁止官方滞后时用裸名跟最新版（须登记 ci.yml `retire` 例外、用全名升级，如 pi-coding-agent）；禁止绕过 brew 单独升级（版本以 brew 为准）。
- 禁止 `which` 指向非 brew 路径的残留副本（删掉 + `hash -r`）。
- 禁止未记录原因与路径就用其他渠道（仅 brew/官方都没有时允许）。

## Tap（禁止其他源）
- 禁止添加 `lz-lunzi/homebrew-buket` 之外的第三方 tap（shell `scripts/brew-tap-guard.sh` + `~/.homebrew/trust.json` 双层拦截）。
- 禁止公式/cask 依赖其他第三方 tap；禁止重复官方已有包。

## 提交/推送（禁止泄漏与绕过）
- 禁止新 clone 不跑 `bash scripts/install-hooks.sh` 就提交（每新 clone / 仓库移动后必跑）。
- 禁止凭证入仓：命中扫描即终止、fail-closed；禁止以「检查跑不起来」为由放行。
- 禁止只扫最终 tree——必须逐 commit diff（含中间提交加过又删掉的凭证）。
- 禁止 tracked 文件留真实值：迁 gitignored `<service>/stack.override.yml`、文档写 `[REDACTED]`、`sshpass -p` 改 `-e`、生成配置 `git rm --cached` + `.gitignore`。
- 禁止 `git push --no-verify` / `git -c core.hooksPath=… push`；禁止靠 GIT_CONFIG 注入绕过（客户端无解，靠服务端 ci.yml `lint` job 兜底）。
- 禁止指望 CI 拦 Container 改动（`on.push.paths` 不含 `Container/**`）。

## 路径约定（禁止错引用）
- 禁止 workflow 引用非 `scripts/homebrew/*.rb`（Homebrew）或 `scripts/scoop/*.ps1`（Scoop）；禁止跨平台工具放错目录（必须 `scripts/` 根目录）。

## 添加包（禁止漏平台与错校验值）
- 禁止只补当前系统那一边——上游发什么平台就补什么平台；禁止官方已有 cask 时重复添加（会被 auto-retire）。
- 禁止下载安装包算 sha256/sha512 或摸内部结构：版本/URL/哈希只从官方 update/release API、官网下载页、上游 release 元数据取。
- 禁止 cask 用非 sha256 的官方值（无值只能 `sha256 :no_check` + 注释指向来源）；Scoop 可直接用官方 sha512。
- 禁止把本机缓存包离线读（7zz/file）的信息当校验值，只用于确定写法。
- 禁止不跑 `python3 scripts/parity_audit.py` 自检（`--emit` 生成骨架，`--out` 指定目录）。

## Scoop 便携化（禁止残留）
- 禁止数据不落 `persist`（目标：解压即用、卸载零残留、可整体迁移）。
- 禁止留 `$PLUGINSDIR`/`uninst*.exe`/redist 残渣。
- 禁止注册表/服务类软件强行便携（无法真便携：notes 写残留点、`pre_uninstall` 清 HKCU，确保非管理员可装可卸）。
- 禁止把依赖 Custom Action 的 MSI 直接当便携包（COM/服务/驱动/运行库全缺）——要么放弃便携，要么 `depends`+installer 补注册；禁止 Burn 捆绑包不逐层解。
- 禁止注册表依赖重的软件强制便携；发布前禁止跳过 `scoop checkup` + 干净虚机「装/用/卸/查残留」验证。
- 写法参考 `bucket/pixpin.json`、`clash-verge-rev.json`、`NeteaseCloudMusic.json`。

## 仓库与 tap（禁止 symlink）
- 禁止 `brew --repo lz-lunzi/buket` symlink 回工作区（必须独立 clone）。
- 禁止让 brew 直读未提交工作区（`brew update` 空操作，其他机器/CI 仍拿旧 formula）；禁止跳过 `git push`→`brew update`→`brew reinstall <formula>`。

## Linux deb formula（禁止踩坑）
- 禁止在 `Dir.chdir(pkg)` 内给 `ar x` 展开 deb 路径（会 exit 9）。
- 禁止用 bullseye 包（链 libssl.so.1.1，Ubuntu 24.04+ 无此库）。
- 禁止 zerotier systemd 加 `-d`（fork 致误判退出，`Restart=always` 反复拉起）。
