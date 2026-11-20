# AGENTS.md

Homebrew tap + Scoop bucket 合并仓库。

## 回复语言

始终用中文回复（代码、命令、路径、报错原文保持原样）。
能自主判断的直接执行，不反复确认；只有不可逆或高风险操作才先确认。

## 平台策略

- **Windows**: Scoop (`bucket/*.json`)
- **macOS (Apple Silicon)**: Homebrew (`Formula/*.rb`, `Casks/*.rb`)
- **Linux**: Homebrew (`Formula/*.rb`)

Mac 全部 M 系列芯片，formula 只需 arm64 架构。

## 结构

```
Formula/              Homebrew formula (.rb)
Casks/                Homebrew cask (.rb)
bucket/               Scoop manifests (.json)

homebrew/scripts/     Homebrew 辅助脚本 (.rb/.py)
scoop/scripts/        Scoop 辅助脚本 (.ps1)
scripts/              跨平台工具（brew + scoop 共用），如 parity_audit.py

.github/workflows/
└── ci.yml               单文件 6 job：update(bump) / retire(官方重复退役) / parity(跨平台缺口) / linux(安装测试) / scoop-ci(manifest 测试) / excavate(scoop 版本自动更新)
```

## Container/ 外部工作区（非 tap 内容）

- `Container/docker_service/` — Docker Swarm 服务编排方案工作区（原独立仓库 `docker-service` 移入）。**进入该目录工作前必读 `Container/docker_service/AGENTS.md`**：只放编排文件、不放构建源代码、不本地 `docker build`、服务一律用在线镜像、运行时数据（`data/`、`logs/`、`cache/`）不入库。
- `Container/` 是外部资产，不是 tap 内容：**不要直接 `git add Container/`**；纳入前先按上述约束清理（源码树、运行时数据、`:local` 镜像引用）。

## 使用

**Windows (Scoop):**
```powershell
scoop bucket add mybucket https://github.com/user/homebrew-buket
scoop install mybucket/<app>
```

**macOS / Linux (Homebrew):**
```bash
brew tap lz-lunzi/homebrew-buket
brew install <formula>
brew install --cask <cask>
```

## 本机软件统一 Brew 维护原则（mac + Linux）

**mac 和 Linux 两平台统一用 Homebrew 维护软件**（Windows 仍走 Scoop）。架构范围：mac 全部 M 系列即 arm64 only；Linux 目前只考虑 x86_64，暂无 ARM Linux。

所有机器上软件一律由 brew 唯一维护，禁止 npm -g、pip --user、手动二进制、wrapper 脚本等第二份副本。安装/升级时按以下优先级判定来源：

1. **官方有且是同一软件且覆盖本机平台** → 用官方裸名（`brew install <name>`）。
2. **重名不同物**（官方同名包是别的软件/项目，只是撞名）→ 不算重复，保留本 tap，用全名 `lz-lunzi/buket/<name>` 装卸升级。
3. **官方只收录部分平台**（如 core 只收录了 mac 版，Linux 没有）→ 缺失平台侧用本 tap；同名软件两平台来源不同属正常，升级时各侧各管。
4. **官方滞后需跟踪最新版** → 登记到 `.github/workflows/ci.yml` 的 `retire` job 例外名单，用全名升级（如 pi-coding-agent）。
- **已有污染清理**：发现 `which <cmd>` 指向非 brew 路径时，删除该副本，`hash -r` 后确认 `which` 指向 brew 路径。
- **版本一致性**：mac / Linux 同名软件版本应一致，以 brew 侧为准；升级用 `brew upgrade`，不要绕过 brew 单独升一份。
- **例外记录**：brew 及官方都没有的软件才允许其他渠道安装，但要在本文件记录原因和路径。

## Tap 白名单

本机 Homebrew 只允许 `lz-lunzi/homebrew-buket` 一个第三方 tap，其他一律禁止添加：

- shell 层：`source scripts/brew-tap-guard.sh`（包装 `brew`，拦截其他 `brew tap`）
- trust 层：`~/.homebrew/trust.json` 只信任 `lz-lunzi/buket`

公式/cask 里不要依赖其他第三方 tap（例如 `hudochenkov/sshpass`、`xiaomiku01/tap`）；
官方已有（如 `homebrew/core/sshpass`）就直接交给官方，不要在本仓重复。

## 提交/推送前强制检查（防凭证泄漏 + 结构错误）

`git commit` / `git push` 前自动跑凭证扫描与 tap 结构 lint，命中即**终止操作**（fail-closed）。

- **主闸**：`bash scripts/install-hooks.sh` 把 `core.hooksPath` 指向 `.githooks/`，之后每次 `git commit` 触发 `.githooks/pre-commit`（`tap_lint.py --staged` + `secret_scan.py --staged`，快扫暂存区），每次 `git push` 触发 `.githooks/pre-push`（`secret_scan.py --hook` 逐 commit + `tap_lint.py --hook` 查待推 tip）。`core.hooksPath` 是本机 `.git/config` 配置、不随 clone 分发，**每新 clone 一份都要跑一次**（写绝对路径，仓库整体移动后重跑）。
- **扫描范围**：stdin 里所有待更新 refs 推出去的**每一个 commit** 的新增行与新增文件名（逐 commit 取 diff，不是只看最终 tree —— 中间提交加过又删掉的密钥同样会外泄）。
- **规则**（`scripts/secret_scan.py`，纯标准库、无第三方依赖）：凭证类文件名（`stack.override.yml`/`htpasswd`/`.pem`/`.key`/`.env`/`.token`/`sentinel.conf`/`credentials.json`/`daemon-keypair.json`/`*.bak` 等）；内部 token 前缀（`ovgm_`/`ovgw_`/`ovr-`/`sk-`/`ghp_`/`AKIA`/`cpk-`/`cs-sk-`）；非赋值形态（`sshpass -p`、`requirepass "..."`、bcrypt/apr1/`{SHA}` 哈希、私钥 PEM 头、`Authorization: Basic`、JWT、URL 内嵌 `://user:pass@`）；敏感 `KEY/SECRET/TOKEN/PASSWORD=<非空值>`；中文「密码/管理密码/数据库密码：`值`」。规则只用形态、**不写入任何真实凭证值**，命中内容脱敏打印。
- **失败即拦截**：扫描器缺失、无 `python3`、脚本异常、发现凭证 —— 任意非零退出都让 `git push` 中止，不会因「检查跑不起来」而放行。
- **被拦截后**：真实值迁到 gitignored `<service>/stack.override.yml`（主 `stack.yml` 只留空 `KEY=`）、文档改 `[REDACTED — 见 gitignored 凭证层]`、脚本 `sshpass -p` 改 `sshpass -e`（`SSHPASS`）、运行时生成配置 `git rm --cached` + `.gitignore`；修完重新提交再 push。
- **结构 lint**（`scripts/tap_lint.py`，纯标准库）：扫冲突标记残留（`<<<<<<<`/`=======`/`>>>>>>>`，含 Scoop `bucket/*.json`）、跨平台 formula 的 macOS x86_64 URL 可解析、cask 缺 `depends_on`。规则精确校准过：`on_macos` 内已有 `on_intel` 分支的 11 个 formula 不误报。`--staged`/`--all`/`--hook` 三模式，退出码 0/1/2（异常 fail-closed）。
- **本地自检**：`python3 scripts/secret_scan.py --all`（凭证）/ `python3 scripts/tap_lint.py --all`（结构）。改规则前后都要跑 `--all` 与规则自测，确保零误报且各规则仍能检出。

### 绕过口与服务端兜底（强制 ≠ 不可绕过）

| 绕过方式 | 处理 |
|---|---|
| `git push --no-verify`、`git -c core.hooksPath=… push` | 明令禁止；`source scripts/git-push-guard.sh` 包装 `git` 拦截这两类写法（只约束当前 shell，`command git` 仍可绕） |
| `GIT_CONFIG_COUNT/GIT_CONFIG_KEY_*` 注入 hooksPath | 客户端 hook 无解，只能靠服务端 |
| **CI 里的自动 push**（`ci.yml` 的 `update`/`retire` 等 job 直接 `git push`，容器里没有 `core.hooksPath`） | 客户端 hook 完全不覆盖；服务端兜底 = `ci.yml` 的 `lint` job（`tap_lint.py --all` + `secret_scan.py --all` + `brew readall --no-simulate`），push/PR/dispatch 触发。分支保护仍需仓库设置 |

> 注意：`ci.yml` 的 `on.push.paths` / `on.pull_request.paths` 只列了 `Formula/**`、`Casks/**`、`bucket/**`、`scripts/**`、`.githooks/**` 等，**不含 `Container/**`** —— 所以 Container 侧改动连 CI 都不会触发。要真正拦住服务端泄漏，除加扫描 job 外还得放开这些路径或另建一个不带 `paths` 过滤的 workflow。

## 路径约定

- Scoop workflow 引用 `scoop/scripts/*.ps1`
- Scoop ps1 脚本用 `$PSScriptRoot/../../bucket` 找 manifests
- Homebrew workflow 引用 `homebrew/scripts/*.rb`（相对 repo root）
- 跨平台工具放 `scripts/`，workflow 用 `python3 scripts/<tool>.py` 调用

## 添加包

**Windows 软件:** `bucket/<name>.json` (Scoop manifest)
**macOS/Linux 软件:** `Formula/<name>.rb` (Homebrew formula)
**macOS GUI 应用:** `Casks/<name>.rb` (Homebrew cask)

同一软件跨平台：两边都加，文件名可不同（Homebrew 用 snake_case，Scoop 用 kebab-case）。

### 跨平台对齐（parity）

加包时必须三平台一起看，上游发什么平台就补什么平台，别只补当前系统那一边：

- 上游有 Linux 构建 → 加 `Formula/<name>.rb`（GUI 用 AppImage + `depends_on :linux`，见 `Formula/orca.rb`）
- 上游有 macOS dmg → 加 `Casks/<name>.rb`；若官方 `homebrew/cask/<name>` 已有，则**不要**重复（会被 auto-retire 弃用），交给官方
- 上游有 Windows zip/exe → 加 `bucket/<name>.json`
- 同名跨平台 CLI 尽量同名（大小写、`-`/`_` 允许不同）

用 `python3 scripts/parity_audit.py` 全量自检：它把 上游 release 资产 vs 本仓覆盖 做矩阵，列出缺口、同仓库多命名、version/url 不一致。`--emit` 可按上游资产自动生成缺失的 formula/cask/manifest 骨架（`--out` 指定目录，默认写仓库，CI 里开 PR 供 review）。

### 校验值获取（禁止下载算哈希）

- 添加/更新包时，**禁止把安装包下载到本地算 sha256/sha512 或摸内部结构**；版本、URL、哈希一律从官方 update/release API、官网下载页或上游 release 元数据获取。
- 上游只发 sha512（如 Electron latest-mac.yml、定制 release API）：Scoop manifest 直接用官方 sha512（`"hash": "sha512:..."`，scoop 支持）；Homebrew cask 只支持 sha256，无法用官方值时用 `sha256 :no_check` 并注释指向官方校验来源，不得为 cask 单独下载算哈希。
- 本机已有缓存的安装包可离线读（7zz/file 等，零网络）确认安装器形态、app 名、bundle id，结果只用于确定 manifest/cask 写法，不作为校验值。
- 例：`Casks/astudio.rb`（:no_check）+ `bucket/astudio.json`（官方 sha512），哈希源 `https://agent.xfyun.cn/xingchen-studio/client/releases/latest`。

## Scoop 便携化（Portable）规范

目标：解压即用、数据全落 `persist`、卸载零残留、目录可整体迁移。

### 包形态优先级与提取方式

| 官方发布形态 | manifest 写法 | Scoop 提取引擎 |
|---|---|---|
| zip/7z 便携包（首选） | 直接 `url` + `extract_dir` | 7-Zip |
| NSIS 安装器 exe | `url` 加 `#/dl.7z` 后缀 | 7-Zip 强解 |
| Inno Setup 安装器 exe | `url` 保持 `.exe` + `"innosetup": true` | innounp |
| MSI | `url` 直接指 `.msi` | lessmsi（优先）/ `msiexec /a` 管理安装 |
| WiX Burn 捆绑 exe | `#/dl.7z` 常失败；用 `wix burn extract` 或 `dark.exe -x` 预解 | dark.exe |

### 便携化三板斧

1. **清残渣**：`pre_install` 删除 `$PLUGINSDIR`、`uninst*.exe`、`redist_packages` 等。
2. **持久化数据**：
   - 程序写自身目录 → `"persist": ["Config", "Data"]`
   - 程序写 `%APPDATA%` → `installer.script` 建 Junction 指向 `$persist_dir`（先迁移已有数据），卸载时 `uninstaller.script` 拆链接（模板见 `bucket/clash-verge-rev.json`）
3. **注册表/服务类软件**：无法真便携。`notes` 说明残留点，`pre_uninstall` 清理 HKCU 键值；确保非管理员可装可卸。

### MSI / 安装器 exe 的便携化边界

- MSI 提取（`msiexec /a` 或 lessmsi）只拿文件，**不执行 Custom Action**：COM 注册、服务、驱动、文件关联、运行库部署全部缺失。此类包（如 VirtualBox）要么放弃便携，要么 manifest 加依赖（`depends`）+ `installer` 脚本补注册。
- Burn 捆绑包内常嵌 MSI + VC 运行库，需逐层 `dark.exe -x` / `wix burn extract` 解出真实 payload。

### 自建便携版流程（官方无 portable 分发时）

1. `scoop install lessmsi innounp dark 7zip` 解出安装器内容（Scoop 遇到对应格式也会自动装这些 helper）
2. RegShot 快照安装前后 diff，找出注册表/文件残留点
3. 用 NSIS（开源 `makensis`）写 nullsoft 便携打包脚本，或直接重打 zip 放 GitHub Releases，manifest 的 `url` 指向该 release
4. 注册表依赖重的软件不强行便携；发布前用 `scoop checkup` + 干净虚拟机验证「装→用→卸→查残留」

### 参考样例

- 纯便携 + persist：`bucket/pixpin.json`
- 安装器强解 + APPDATA Junction：`bucket/clash-verge-rev.json`
- NSIS 强解 + 数据迁移：`bucket/NeteaseCloudMusic.json`

## 仓库与 tap 分离（强制）

仓库 ≠ tap。本机 `brew --repo lz-lunzi/buket` 必须是独立 clone（`/home/linuxbrew/Homebrew/Library/Taps/lz-lunzi/homebrew-buket`），**禁止** symlink 回工作区。改 formula 的生效流程固定为：

```bash
git push
brew update
brew reinstall <formula>
```

不要让 brew 直接读未提交的工作区文件；那样 `brew update` 是空操作，其他机器/CI 拿到的仍是旧 formula。

## Linux deb formula 踩坑

- `ar x` 的 deb 路径必须在 `Dir.chdir(pkg)` **外**展开。块内 `File.expand_path(deb)` 会得到 `pkg/<deb>`，`ar` 以 exit 9 失败（`zerotier-one`、`clash-verge-rev` 已修）。
- 优先 Debian bookworm 及以后（链接 `libssl.so.3`）。bullseye 包链接 `libssl.so.1.1`，Ubuntu 24.04+ 已无，运行时报 `error while loading shared libraries: libssl.so.1.1`。
- systemd 托管 zerotier：`Type=simple` + 前台 `ExecStart=.../zerotier-one`，不要加 `-d`（fork 后 systemd 误判退出，`Restart=always` 会反复拉起）。

## Linux apt 维护规则（Ubuntu 26.04 本机）

apt 只留系统底座（内核、驱动、桌面、库、系统服务）；用户 CLI 一律 brew。

- **与 brew 重叠的 apt 包**：brew 装好并 `which` 验证后 `apt purge`；被系统包依赖的（如 `curl`）只 `apt-mark auto`，不 purge。systemd unit 里硬编码 `/usr/bin/<cmd>` 的同步改成 `/home/linuxbrew/.linuxbrew/bin/<cmd>`（如 `jfs-s3bridge.service` 的 socat）。
- **重名不同物**：apt `orca` 是 GNOME 读屏器，与 brew Orca 无关；已删。
- **桌面元包 Recommends 不必保留**：`ubuntu-desktop-minimal` 只是 Recommends `cloud-init`、`orca`、`firefox`，删掉不影响元包。cloud-init 已 purge 并清 `/etc/cloud` `/var/lib/cloud`；`brltty` 已删。`spice-vdagent` 是元包**硬依赖**，删会连带卸 `ubuntu-desktop-minimal`，保留。
- **虚拟机相关组件保持中立**：`open-vm-tools*`、`spice-vdagent`、`qemu-guest-agent`、`virtualbox-guest-*` 等不按「实体机用不到」自行判定删除；是否保留由用户决定，删前必须先确认。（`open-vm-tools*` 曾被未经确认删除，需要时 `apt install open-vm-tools open-vm-tools-desktop` 恢复。）
- **纯 Wayland 空包**：`xwayland`（`2:24.1.10-1+noreinstall`）是本机自制空包 + hold，满足 `ubuntu-session`/`libmutter` 依赖，勿删；`firefox` hold 防重装。空包版本号必须**高于**源里版本，否则会出现在 `apt list --upgradable` 并卡住升级。
- **NVIDIA**：已去掉元包 `nvidia-driver-580` 及其强依赖的 `xserver-xorg-video-nvidia-580`/`xserver-xorg-core`/`xserver-common` 空包（`=` 精确版本依赖会冻结整套驱动）；实际驱动包已 `apt-mark manual`，`apt upgrade` 正常跟进。换代（590 等）需手动装新版并重做空包。
- **phased updates**：`/etc/apt/apt.conf.d/99-phased-updates` 设 `APT::Get::Always-Include-Phased-Updates "true"`，`apt upgrade` 不再 deferred。
- **自动更新已关**：`apt-daily*.timer`、`unattended-upgrades` 均 disabled，只手动 `apt update && apt upgrade`。
- **大版本升级前**：`apt-mark unhold xwayland firefox`，否则 `do-release-upgrade` 可能冲突。
- **containerd（已切 brew）**：`sh.brew.containerd.service`（unit 拷自 `opt/containerd/sh.brew.containerd.service` 到 `/usr/lib/systemd/system/`）+ `/etc/systemd/system/sh.brew.containerd.service.d/override.conf`：`--root /mnt/ssd/CloudStorage/Virtual/Docker/containerd`、NTFS 硬闸、`Environment=PATH` 含 brew `sbin`（runc 来自 brew）。`sh.brew.docker-engine` override 已 `After=`/`Wants=` 它并同样设 PATH。`containerd.io` 与 `docker.list` 已删；`/etc/containerd/config.toml`（`disabled_plugins = ["cri"]`）手动保留。brew 升级 containerd 后若 unit 模板变化，需重新 `install` 到 `/usr/lib/systemd/system/`。

## 开机自检

- `boot-audit.timer`（开机后 3min）跑 `/usr/local/sbin/boot-audit`：对 failed 的 system/user unit 先 reset 再重启一次；jfs-ol 没挂载就重挂；检查 swarm（期望本机 `active`、是 manager、集群 3 manager，有 manager 不可达也报）、etcd 3/3 健康、三套 PG（buzz/multica/lobehub）各自 1 主 1 streaming 副本、jfs sentinel 3 票；同时扫本次 boot 日志里的回归信号（swarm 超时、juicefs 首挂失败、`Failed at step EXEC` 缺可执行文件）。发现问题发桌面通知给 liu，详情看 `journalctl -u boot-audit -b`。unit 的 drop-in `path.conf` 补了 brew PATH（缺了它 `docker` 找不到，检查会全部静默失效）。
- unit 里调 `timeout` 一律写 `/usr/bin/timeout`；brew 没装 coreutils，`/home/linuxbrew/.linuxbrew/bin/timeout` 不存在（dockerd 的 `tailscale wait` 曾因此被静默跳过）。
- **集群拓扑实测（2026-11-15）与文档不符**：在 `liu@ubuntu-home` 上 `docker node ls` 显示 `ubuntu-home` 是唯一 Leader/manager，`ubuntu`、`mini-server` 为 worker，`fdq-server` Down，`orbstack` 已不在集群，即只剩 1 个 manager（无 quorum）。节点 label 仍在：`ubuntu=role=compute,tier=primary`、`ubuntu-home=tier=secondary`、`mini-server=tier=edge`。`Container/docker_service/nodes/swarm.md` 的「ubuntu-1 Leader / 3 manager」与 boot-audit「集群 3 manager」期望均已过时，别照抄；排查或部署前先 `docker node ls` 实测。Mac 侧 `docker` CLI 与 OrbStack socket 都不存在（`~/.docker/config.json` 里 `currentContext=orbstack` 是残留），`docker --context orbstack` 不可用。
- **arp-weaknet.service**（内网学习实验，纯本机资产，不进本仓）：脚本实体 `/usr/local/sbin/arp-weaknet.py` + unit `/etc/systemd/system/arp-weaknet.service`。多目标：unit 里 `TARGET_MACS` 逗号分隔（现为 `22:29:42:f9:11:e7` + `2a:5b:3f:63:6f:45`），按各 MAC 定位目标 IP：优先读取路由器 `devInfo?type=1/0` 在线设备列表（cookie 在 root 600 的 `/etc/arp-weaknet.conf`，经 unit `EnvironmentFile` 注入），处理 IP 变化与离线；查询失败才回退 ip neigh + 主动 ARP 扫描（手工构造 op=1 广播请求、解析 op=2 应答，不依赖目标回 ICMP），兜底支持同 MAC 多 IP，但 neigh 候选必须实际 ARP 应答且 MAC 匹配才采用，单 IP 连续 3 次 ARP probe 无应答才判离线。双向 ARP 单毒 + nft `inet arppoison` 表 limit 丢包模拟弱网；IPv6 只做 fe80 链路本地：可选 8080 `getuserdevinfo.asp` 识别，未配置凭据时用 IPv6 neigh + MAC 推导 EUI-64 候选 + NDP NS/NA 实测；目标休眠不回 NA 时，只有存在同 MAC 邻居记录才用 EUI-64 兜底，避免把无邻居记录的离线设备判在线。双向 NDP NA + 独立二层中继及同 RATE 令牌桶（链路本地地址不可交给内核路由转发，中继未就绪不发 NDP）；不处理全球 IPv6，不改 IPv6 forwarding/默认路由。目标离线自动清表。日志带网段存活主机数，用于区分「目标真下线」和「目标在线但 IP/MAC 变了」。调弱网档改 unit `Environment="RATE=..."` 后 `daemon-reload + restart`。停止即恢复（ExecStopPost 清表）。注意 `ip neigh show dev <if>` 输出无 `dev` 列，正则别带；本机 AF_PACKET 接收 socket 绑定 `(LAN_IF, 0)`，绑定协议号会收不到包，发送 socket 仍可绑定协议号。

## 本机已知问题

- Orca（Electron 43）原生 Wayland 下粘贴得到旧内容/空、终端复制失败，是同一根因：Electron #54645（主进程无 serial 程序化写入失败后自锁选区，读全走本地缓存）。**禁止用 `--ozone-platform=x11` 绕过**（2026-10-31 用户明确要求保持原生 Wayland）。处理：重启 Orca 清锁死，或 `printf x | wl-copy` 借外部写入触发 cancelled 就地解锁；少用 agent 自动写剪贴板可降复发。Orca 1.4.245 已含官方部分修复 #27772；读侧 #26917 与 Electron 上游均未修，等新版 `brew upgrade orca`。journal 判读签名：`clipboard:writeTerminalText ... Wayland clipboard write failed`。
- 自制内核 7.0.0-38 上 pwsh（.NET 8/9，容器里也复现）随机 SIGSEGV(139)：`dotnet/runtime#121977` startup-profile（`$HOME/.cache/powershell/StartupProfileData-NonInteractive`）损坏问题，负载越大崩率越高（Pester discovery 7.4.6 必崩、7.5.0 约 3/10）。上游无修复。缓解：跑 pwsh 前 `rm -f` 该文件；CI 里 scoop-ci 的 Test Bucket 已加 bash 外层重试。全宿主排查 SIGSEGV 退出码时先想到它。
- OpenViking 网关「连续 N 次未命中」告警判读（2026-11-01 排查结论）：网关容器时钟是 UTC（比宿主机慢 8h），看日志先换算。请求日志在容器内 `/app/.openviking/gateway/management.sqlite3` 的 `request_logs`（time 列 + value JSON），可 import `openviking_gateway.overview.cache_alerts(logs, now)` 复现告警；告警要求同一对话连续调用 gap ≤300s，跨渠道轮换（upstream_id 变化）不会触发，触发即同渠道真实未命中。
- 网关密钥（`ovgw_`）支持自定义：`POST /gateway/admin/keys` 的 body 传 `key` 字段即按指定值签发（2026-11-02 补丁，见 `/docker-data/jfs-ol/openviking/patches/management.py` issue_key）；不传则随机生成。存量密钥换值只能改库：`management.sqlite3` 的 `objects` 表 `kind='keys'` 行，id 是密钥的 sha256 hex，`value` 必须是 **BLOB**（紧凑 JSON bytes，写 TEXT 会报 `startswith ... not bytes`），并同步更新 `prefix` 为密钥前 12 字符。客户端密钥副本散落在 `~/.hermes/config.yaml`、`~/.omp/agent/models.yml`、`~/.codex/config.toml`、`~/.pi/agent/models.json`、`~/.config/systemd/user/hermes-gateway.service.d/openviking.conf`。
- **MagiCrew 远程登录补丁插件**（2026-11-06 起，取代下面两条旧桥接方案）：`hub-magicrew`/`hub-magicrew-intl` 登录走自研插件 `magpie-magicrew-remote-login`（源码 `/docker-data/magpie/config/plugins-src/magpie-magicrew-remote-login/`，注册于 plugins.json，options 含 accessToken 口令）。插件监听 `0.0.0.0:3489`（swarm 已发布该端口，spec 持久），内网任意节点浏览器开 `http://<host>:3489/?key=<口令>` 用手机号+密码或粘贴 JWT+组织码登录；成功经 `client.auth.set` 直写 hub 账号槽（channel=magicrew/magicrew-intl，无 expires），续期/签到由 hub 接管；同 accountId 未过期拒绝覆盖。与 hub 解耦（不 import 其内部文件），hub/插件升级不影响。**官方风控坑：请求头缺 `referer: <site.web>/` → `/api/v1/*` 回 403 空包（x-tt-system-error）**，hub 自带 headersFor 无 referer，其密码/JWT 登录也会 403。旧 forwarder/CDP 桥不再维护，勿恢复；MonkeyCode 仍是 CDP 渠道未覆盖。
- **magpie OAuth 回调转发器**（已废弃 2026-11-06，见上条；2026-11-02 设计，2026-11-04 改宿主 systemd 兜底）：插件登录流的回调监听绑在 magpie 容器内的 `127.0.0.1:<随机端口>`，宿主机浏览器够不到（swarm 只发布 3425/3430），表现为浏览器「无法访问 127.0.0.1:xxxxx」。回调 URL 由打包进 `/magpie` 单二进制的 `magpie-providers-hub` 生成，**禁止改原插件**（改它=改镜像，升级即失）——适配做在宿主网络侧：systemd 服务 `magpie-oauth-forwarder`（`/etc/systemd/system/magpie-oauth-forwarder.service`，User=liu，跑 `~/magpie-oauth-forwarder/forwarder.js`，`DOCKER_BIN` 指 brew docker）。每秒扫 magpie 容器 `/proc/net/tcp` 的 `0100007F` LISTEN 端口，在宿主 `127.0.0.1` 同端口起转发，连接到达时 `docker exec` + 容器内 bash `/dev/tcp` 桥接；cid 每次连接重新解析，magpie 重启/升级均不影响。宿主端口被占时记一次 skip 日志后永久跳过（3477/3479/3488 是 magpie 常驻回环端口）。不依赖 swarm（swarm 丢 quorum 时转发器照常工作；曾以 swarm service 部署，因 swarm 无 leader 改 systemd，`docker run` 禁令不涉及）。2026-11-04 曾有手工 socat+`magpie-oauth-proxy` 适配（硬编码 CID、无守护）已全部清理。排障：`journalctl -u magpie-oauth-forwarder`。
- **magpie 浏览器登录 CDP 桥 v2**（已废弃 2026-11-06，仅留档；2026-11-04）：providers-hub「浏览器登录」机制=容器内拉起 Chrome/Edge/Brave/Chromium（argv 带 `--user-data-dir=/tmp/...`、`--remote-debugging-port=0`、授权 URL），8s 内轮询 `<user-data-dir>/DevToolsActivePort` 再连 `ws://127.0.0.1:<port>` 驱动浏览器读凭据；容器里没有浏览器也没有显示服务，且 Edge 155 不写 DevToolsActivePort 文件。桥接（全部随 service spec/挂载持久，升级免疫）：① `bridge.sh`（readonly bind-mount 成容器 14 个浏览器名，/usr/local/bin+/usr/bin × 7）把完整 argv 投递到 `/config/oauth-launch/launch-<tok>.json` 并保持存活、轮询 `ack-<tok>` 打到 stderr 兜底；② forwarder.js watcher 用宿主真 Edge 启动：**持久 profile `profiles/cdp-main`**（一次性 rsync 克隆自日常 Edge `~/.config/microsoft-edge`，排除 Extensions/Service Worker/各类缓存，234M；删 Singleton*；Edge spawn env 带 `DBUS_SESSION_BUS_ADDRESS` 让 keyring 可解锁 cookie）——登录态跨渠道跨次数复用，CDP 实例活着时新登录走 `/json/new` 开新标签页不重复 spawn（spawn 前先 `fetch /json/version` 探活）；CDP 端口固定 9223；Edge 155 不写 `DevToolsActivePort` 文件，从 `/json/version` 取 `webSocketDebuggerUrl` 路径自造内容（`9223\n<wsPath>`）经 `docker exec` 写回容器 user-data-dir，并写 `ack-<tok>`；③ CDP 连通三层：容器内 bun 中继（`cdp-relay.js`，bun 路径动态发现 `/config/cache/magpie/bun/*/magpie-bun`）监听 `127.0.0.1:9223` → 宿主网关 IP（容器 `ip route` default）→ 宿主 `socat`（`TCP-LISTEN:9223,bind=<gw>`）→ Edge 回环 CDP。注意：`/dev/tcp` 探测必须用 bash（dash 会报 Directory nonexistent）；`/config/cache` 是 root 700，投递目录只能放 `/config/oauth-launch`（777）。stub 的 tok/ack/json 文件名三方约定一致。
- 网关 model `group/smart-split` 走本机 magpie 中转（`http://magpie:3425`，容器 `magpie_magpie.*`，数据在 `/docker-data/magpie/config/magpie/`）。magpie 会话亲和按 conversation id + served model 固定，group 内换模型（glm-5.3-flash↔deepseek 等）必破缓存；`routing/*.jsonl.gz`（served/usage/tries）与 `request-archive/<date>/*.json`（完整请求响应，`requestTruncated` 时响应体缺失）是判读缓存的原始数据。
- 缓存 0% 根因分级：① upstream 响应不带 `prompt_tokens_details`（trae-cn / trae-global 两天 1972 条 ≥30k 调用无一携带，magpie 无从回传，后台有无命中都按 0 算）；② zcode（GLM-5.3）仅重试路径（tries≥3 或 workbuddy 404 兜底后命中的老路径）不带缓存字段，正常路径 440/440 回传；③ magpie 多渠道轮换会被亲和挡住，不是主因。判别条件是**当时谁在服务**：zcode/9router/antigravity/autoclaw/codearts/openrouter/raccoon 服务时网关就能看到命中（proto chat/anthropic 都一样，如 anonymous-2690 chat 会话被 trae-cn 服务也是 0 命中、bb 会话 14:37 起切到 zcode 立刻命中）；三条告警（streak 8/4/4）分别对应 trae-global deepseek（70-87k 输入）与 trae-cn glm-5.3-flash（51k 输入）连续服务的会话。
- **DeepSeek Harness（dsh-web 容器）已装 dsh-superagent 插件**（2026-11-04）：容器 `dsh-web`（非 swarm，`--restart unless-stopped`，数据 `/docker-data/deepseek-harness-local/data`），DSH 0.2.1-rc.5（`.npm/_npx/b5e10b118beccd0f`；另一份 0.1.2-rc.1 是 entrypoint-fast.sh 遗留，勿用）。插件以 `link:` 装进 profile web（`profiles/web/package.json` 的 bundles），clone 在容器内 `/app/data/dsh-superagent`，stateDir `/app/data/superagent-state`（profiles/web/cordis.patch.yml 首条）。两处手工 patch：① 插件 `lib/index.js` 的 `sameOrigin()` 信任 `dsh.r9zbjcb.dpdns.org`（面板管理 API 否则 403）；② `start-only.sh` 启动前 `rm -rf /app/data/superagent-state.lock`（容器硬杀后锁残留会致插件激活失败 `Lock file is already being held`）。插件升级：容器内 `cd /app/data/dsh-superagent && git pull && pnpm install && pnpm build`，再重打 sameOrigin patch + 重启。GitHub/飞书 Source 未配置（面板报 repositoryUnset 属预期）。
- **Swarm ingress 网络 ID 分裂（2026-11-15 实踩）**：Leader（ubuntu-home）的 `ingress` 是 `bqhfkcfxh2ut…`、worker（ubuntu）是 `etecl9m7k4ws…`（都 swarm-scope、Ingress=true，但 ID 不同）。以默认 ingress 模式发布端口的服务，容器创建报 `failed to set up container networking: network <Leader ingress ID> not found`；不发布端口的服务（如 mysql）正常。新服务一律 `ports.mode: host`（openlist/openviking/paseo/juicefs 已有先例），端口只在该节点可达、别指望跨节点 mesh。集群里**没有 traefik 服务**，各栈 `traefik.*` labels 是死配置。这是集群层异常，别手删/重建 ingress 去修（会打断该节点所有已发布端口的服务）。
- **LoopForge 已上线（`Container/docker_service/loopforge/`，2026-11-15）**：上游 `Tencent/LoopForge` 只有 Docker Compose 单机部署、无 swarm 支持；其 `compose.yaml` 的 `profiles`/`depends_on`/命名卷/`restart` 在 stack deploy 下被忽略，`start.sh` 的初始化也不存在。栈按本仓规范重写：`ghcr.io/tencent/loopforge:0.3.8` + `mysql:8.4` 官方镜像零 build，钉 `tier == primary` 单节点，保留 `/var/run/docker.sock` 沙箱能力（用户确认），工作区按「宿主/容器同绝对路径」bind 到 `/docker-data/loopforge`（本地盘例外），`AGENTFLOW_DOCKER_NETWORK=svcnet`。ghcr.io 直连超时，经 `ghcr.1ms.run` 拉取后 `docker tag` 回官方名。base tables 由应用自建，但 `migrations/001_run_obs_generated_columns.sql`（两条 ALTER，不可重复执行）与 `migrations/seed/*.sql` 必须手动灌入 mysql 容器（已灌，`projects=1`）。管理员在浏览器注册（当前 `AGENTFLOW_ALLOW_SIGNUP=true`，注册后应改 false 重部署）。访问 `http://ubuntu:8324`（`mode: host`）。凭证在 gitignored `stack.override.yml`。

## Paseo（本机 daemon + 客户端）

本机 ubuntu-home 是 Paseo daemon 节点；客户端分布在 liumac-mini、fdq1c6gcd4、手机。

- **身份以 serverId 为准，不看 hostname**：本机 `srv_EjJosQCWV7dF`，`~/.paseo/server-id` 与 `daemon-keypair.json` 均为 2026-10-17 01:00 生成（当天重装 App，旧身份作废）。客户端里囤积的 `srv_OKQMfXSTd6Ve`、`srv_lT3INhVdqisZ` 是旧身份残留，指向它们会一直显示离线。
- **离线排查顺序**：`paseo daemon status --json` 看 `localDaemon`/`connectedDaemon` → `~/.paseo/daemon.log` 里 `relay_control_connected` 只是信令通道，`relay_data_connected` 才是真有客户端接入 → 客户端 `paseo host ls --json` 核对 `serverId`。`connectedDaemon: unreachable` 且报 `Unexpected server response: 503` 说明 supervisor 正在关闭（日志有 `stopping captured supervisor ... reason: 'manual_ipc'`），不是网络问题。
- **relay 依赖 DNS，必须固定 IPv4**：`relay.paseo.sh` 有 AAAA 但本机无 IPv6 默认路由（上游 getpaseo/paseo#3869 Happy Eyeballs 250ms）。历史日志里成百上千次 `relay_control_disconnected code=1006` + `relay_error getaddrinfo EAI_AGAIN relay.paseo.sh` 即由此而来，另有 `relay_control_stale_terminating`（>30s 无心跳误杀）。已在 `/etc/hosts` 固定 `66.241.124.134 relay.paseo.sh`；relay 换 IP 时要删掉这行。上游 DNS `114.114.114.114` 有间歇 UDP 超时，DNS 排查时先怀疑它。
- **直连冗余**：`~/.paseo/config.json` 的 `daemon.listen` 为 `0.0.0.0:16767`，靠 `/etc/nftables-docker-lockdown.nft` 里的 `tcp dport 16767 drop`（同表先 `iifname { "lo", "tailscale0" } accept`）限制为只允许本机和 tailnet。客户端直连填 `100.100.36.90:16767`、SSL 关。注意从本机 curl 自己的 LAN IP 会走 lo，验证拦截要用容器（`docker run --rm --network bridge ... http://192.168.1.4:16767`）。
- **升级走 brew，别用 App 内更新**：`brew upgrade --cask paseo`（App）+ `brew upgrade paseo paseocli`（本 tap）。代理 `http://100.86.160.17:7891`（fdq 本机用 `127.0.0.1:7891`）。App 内 updater 会被网络掐成 `net::ERR_CONNECTION_CLOSED` / `ERR_TIMED_OUT`，且 stable 通道曾长时间只给同级版本。
- **官方 cask 与本 tap formula 不能并存**：官方 `homebrew/cask/paseo`（Linux 装到 `~/Applications/Paseo.AppImage`，不带 `.desktop`）与本仓 `Formula/paseo.rb`（装到 Cellar，带 `.desktop` + 图标）同时装会互相抢。当前只留 formula；启动器条目 `~/.local/share/applications/paseo.desktop` 必须指向 `opt/paseo/share/applications/paseo.desktop`，否则点开是旧版本。`bin/paseo` 被 `paseocli` 的影子链接占用属正常（brew 会报 shadowed 警告）。
- **0.13.0 的 connected hosts**：`paseo host add 100.100.36.90:16767 --label ubuntu-home` 把远端 daemon 挂到本机 daemon 下，`paseo host ls --json` 的 `status: online` + `serverId` 一致才算通。已在 liumac-mini、fdq1c6gcd4 各加一条。
- **客户端本地旧条目删不掉**：App 侧边栏 host 列表存在客户端本地（`~/Library/Application Support/Paseo` 的 LevelDB），无 CLI 可删，必须在界面里删掉旧条目后重新配对（`paseo daemon pair` 或直连）。macOS 上用 `open --args` 传 CDP 调试端口启动 App 不生效，别指望远程点界面。
