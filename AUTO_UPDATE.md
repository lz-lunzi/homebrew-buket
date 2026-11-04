# 自动更新说明

## 使用的 Homebrew 命令

本仓库逐个 formula/cask 调用官方命令检测并更新版本：

| 命令 | 用途 |
|--------|------|
| `setup-homebrew` (Action) | 安装和配置 Homebrew 环境 |
| `brew bump-formula-pr --write-only` | 检测并更新单个 Formula 版本 |
| `brew bump-cask-pr --write-only` | 检测并更新单个 Cask 版本 |

WorkBuddy Linux：图标按 deb 中的原始尺寸目录安装；formula 修复经 `git push`、`brew update` 生效，再运行 `brew install --formula lz-lunzi/buket/workbuddy`，不直接覆盖本机 tap。

## 自动更新工作流

### 配置文件

`.github/workflows/ci.yml`（`update` job）

- **触发条件**：
  - 每天 01:00 (北京时间，UTC 17:00) 自动运行
  - 支持手动触发 (`workflow_dispatch`)

- **更新流程**：
  1. 设置 Homebrew 环境 (`setup-homebrew`)
  2. 逐个调用 `brew bump-formula-pr` / `brew bump-cask-pr` 检测并更新

- **前置条件**：
  - 需要配置 `HOMEBREW_GITHUB_API_TOKEN` Secret（需要比默认 `GITHUB_TOKEN` 更高权限的 Personal Access Token，用于创建 PR）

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
2. 更新对应的 `.rb` 文件中的 `version` 字段
3. 获取下载文件的 SHA256（如果需要）
4. 提交并推送到 GitHub

```bash
# 获取 SHA256 示例
curl -sL <download-url> | shasum -a 256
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
