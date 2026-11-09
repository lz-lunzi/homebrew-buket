# 自动更新说明

## 版本检测与更新机制

`update` job 跑 `python3 scripts/bump_packages.py`：一次 `brew livecheck --json` 拿到全部包的最新版本，再逐个改文件。**GitHub release 分发的包零配置自动更新**（见下节），其余才回退到官方命令：

| 机制 | 用途 |
|--------|------|
| `python3 scripts/bump_packages.py` | 批量 livecheck + 通用 GitHub release 更新（主路径） |
| `brew bump-formula-pr --write-only` | 回退：非 GitHub / 无 digest 的单个 Formula |
| `brew bump-cask-pr --write-only` | 回退：非 GitHub / 无 digest 的单个 Cask |
| `ruby homebrew/scripts/update_multiarch.rb` 及 `update_*.rb` | 多架构二进制、CDN / yml feed 等专属更新 |

WorkBuddy Linux：图标按 deb 中的原始尺寸目录安装；formula 修复经 `git push`、`brew update` 生效，再运行 `brew install --formula lz-lunzi/buket/workbuddy`，不直接覆盖本机 tap。

## 自动更新工作流

### 配置文件

`.github/workflows/ci.yml`（`update` job）

- **触发条件**：
  - 每天 01:00 (北京时间，UTC 17:00) 自动运行
  - 支持手动触发 (`workflow_dispatch`)

- **更新流程**：
  1. 设置 Homebrew 环境 (`setup-homebrew`)
  2. 跑 `python3 scripts/bump_packages.py`：批量 livecheck，GitHub release 包走通用引擎，其余回退 `brew bump-*-pr`
  3. 跑 `ruby homebrew/scripts/update_multiarch.rb` 与各 `update_*.rb` 专属脚本
  4. `git add -A` + 提交 + push

- **前置条件**：
  - 需要配置 `HOMEBREW_GITHUB_API_TOKEN` Secret（需要比默认 `GITHUB_TOKEN` 更高权限的 Personal Access Token，用于创建 PR）

### 通用 GitHub release 更新（零配置）

`scripts/bump_packages.py` 对**所有** GitHub release 分发的 formula/cask 自动生效，无需白名单、无需逐包登记：

- 从文件里任意 `github.com/owner/repo` 的 url / homepage 推断仓库；
- 从现有 `.../releases/download/<tag>/` 提取 tag 模板（兼容 `v#{version}`、`#{version}`、硬编码版本号），再依次试 `v<version>` / `<version>` / 最近 releases 定位对应发布；
- 校验值一律取 GitHub Release API 每个 asset 的 **`digest: sha256:...`** 字段 —— 官方值、零下载，符合 AGENTS「校验值获取（禁止下载算哈希）」，不再依赖 SHA256SUMS 文件或本地计算；
- 自动改 `version`、渲染 url 里的版本号（**保留 `#{version}` 插值模板**，只替换硬编码旧版本号）、把每个 64 位 `sha256` 行按就近 url 换成对应资产的 digest；
- 天然覆盖 `on_arm`/`on_intel` 分架构 cask、嵌套 `on_macos`/`on_linux` 块、`sha256 :no_check`（只改 version + url，不查 API）、以及普通单资产包；
- 找不到 repo / release / digest 时**不写文件**，回退 `brew bump-*-pr`；仍失败则打印 FAILED。

> 仍按各自机制处理的例外：`version { ... }` 哈希形式 cask（无单一 version 行）、多架构二进制 formula（`update_multiarch.rb`）、Virtualenv formula、CDN / yml feed 分发（专属 `update_*.rb`）。

### 支持的自动更新

#### Formula

- 多架构二进制（`update_multiarch.rb`）：bifrost、flclash、kilocode、multica-cli、octopus、omp、orca、p2wlan、p2wlan-cli、prime-agent
- 专用脚本：cline（`update_cline.rb`）、octop（`update_octop.rb`）、trae-cli（`update_trae.rb`）
- 专用脚本：agnes-code（`update_agnes.rb`，一次更新 Casks + Formula + bucket/agnes-code.json；版本/校验值取自 electron-updater 三个 yml feed，零下载，cask/formula 为 `sha256 :no_check`，bucket 用官方 sha512 转 hex）
- 其余跨平台 formula：`brew bump-formula-pr` 逐个检测更新

> ⚠️ **qodercli**：livecheck 已 skip（无公开版本 API），版本需手动更新。

#### Cask
ai-gateway、codebuddy-cn、flclash、github-store、nyro、otty、quotio、skills-manage、skills-manager、v2rayn、xterminal、z-code、zenflow

> ⚠️ **otty**：版本为 `:latest`，无法追踪版本变更，自动更新会跳过。
> ⚠️ **codebuddy-cn / z-code / xterminal**：CDN 分发，livecheck 有限支持。
> ⚠️ **qodercli**：livecheck 依赖 release 页面正则，可能不稳定。

### 手动更新流程

当自动更新无法工作时：

1. 从官网或 GitHub releases 获取最新版本号
2. 更新 `.rb` 的 `version` 与 url 里的版本号（保留 `#{version}` 模板）
3. 校验值从官方 release API / 元数据获取（**禁止下载安装包到本地算哈希**，见 AGENTS「校验值获取」）
4. 提交并推送到 GitHub

```bash
# 官方 release API 每个 asset 直接带 digest 字段（零下载）
curl -s https://api.github.com/repos/<owner>/<repo>/releases/tags/v<version> \
  | jq -r '.assets[] | "\(.name)  \(.digest)"'
```

### 用户更新方式

```bash
# 更新 Homebrew
brew update

# 升级所有应用
brew upgrade

# 升级特定应用
brew upgrade omp
brew upgrade --cask github-store
```

## 跨平台缺口审计

### 配置文件

- 脚本：`scripts/parity_audit.py`
- 工作流：`.github/workflows/ci.yml`（`parity` job）

### 作用

把每个包「上游 release 实际发布的平台」与「本仓库覆盖的平台」做矩阵对比，找出漏配：

- 上游有 Linux 构建但本仓无 `Formula/<name>.rb`
- 上游有 macOS dmg 但本仓无 `Casks/<name>.rb`（且官方 `homebrew/cask` 也没有）
- 上游有 Windows 包但本仓无 `bucket/<name>.json`
- 同一上游仓库在本仓用了多个不同命名
- cask/formula/manifest 声明 `version` 与 URL 里嵌的版本不一致

npm / pypi 源视为天然跨平台；`formulae.brew.sh` / 官方 Scoop bucket 已有的包不算缺口（避免与 auto-retire 冲突）。

### 运行方式

```bash
python3 scripts/parity_audit.py            # markdown 报告
python3 scripts/parity_audit.py --json     # 机器可读
python3 scripts/parity_audit.py --only flclash karing multica
python3 scripts/parity_audit.py --emit --out /tmp/out   # 只生成到临时目录
```

`--emit` 会按上游资产生成缺失条目的骨架（含 sha256），生成物带 `TODO` 需人工确认。
工作流在**每日定时 / 手动触发**时执行 `--emit` 并开 PR 供 review，不会直接改 main；
PR 事件只做只读检查并写入 Step Summary。

## 自动退役机制

当某个包已被官方 `homebrew/core` 或 `homebrew/cask` 接管时，本 tap 会自动标记为 `deprecate!` + `disable!`，引导用户迁移到官方版本。

### 配置文件

`.github/workflows/ci.yml`（`retire` job）

- **触发条件**：
  - 每天 10:00 (北京时间) 自动运行
  - 支持手动触发 (`workflow_dispatch`)

- **检测流程**：
  1. 遍历 `Formula/*.rb` 和 `Casks/*.rb`
  2. 对每个包调用 `https://formulae.brew.sh/api/{formula|cask}/<name>.json`
  3. HTTP 200 = 官方已有 → 调用 `homebrew/scripts/add_retire.rb` 添加 `deprecate!` + `disable!`
  4. HTTP 404 = 官方没有 → 跳过
  5. 有变更时创建 PR

- **标记效果**：
  - `deprecate!`：立即生效，用户 `brew upgrade` / `brew install` 时显示警告
  - `disable!`：6 个月后生效，届时无法再从本 tap 安装
  - `replacement_cask` / `replacement_formula`：提示用户官方替代品

### 用户迁移方式

已装本 tap 版本的用户，看到 deprecate 警告后迁移：

```bash
# 卸载本 tap 版本
brew uninstall --cask otty
# 安装官方版本（homebrew/cask 优先级高于第三方 tap）
brew install --cask otty
```

### 当前已退役的包

| 包名 | 类型 | 官方位置 | 退役日期 |
|------|------|---------|---------|
| `otty` | Cask | `homebrew/cask/otty` | 2026-07-21 |
| `codebuddy-cn` | Cask | `homebrew/cask/codebuddy-cn` | 2026-07-21 |
