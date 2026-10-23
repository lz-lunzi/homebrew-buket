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

## 本机已知问题

- Orca（Electron 43）原生 Wayland 下粘贴可能得到旧内容/空内容：Electron #54645、Orca #26917。绕过：`orca --ozone-platform=x11`；重启 Orca 可清掉进程内卡住状态。
