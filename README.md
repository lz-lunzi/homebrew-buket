# homebrew-buket

Homebrew Tap 仓库，包含实用工具的 Casks 和 Formulas

## 可用工具

### ToDesk - 远程桌面软件

[ToDesk](https://www.todesk.com/) 是一款免费、安全、流畅的远程桌面软件，支持跨平台连接，提供高性能远程控制体验。

**主要功能：**
- 超强性能：最高支持 8K 和 360FPS 帧率画质，<3ms 超低延迟
- 隐私保护：隐私屏防窥和远程关闭物理屏
- 外设映射：支持映射游戏手柄、数位板、游戏鼠标、摄像头、麦克风
- 全平台覆盖：Win/Mac/Linux/Android/iOS/鸿蒙
- 高速文件传输：支持拖拽与复制粘贴，专享高速服务器
- 安全守护：移动端主设备二次验证
- 多屏协作与虚拟屏：自由驾驭多屏电脑和支持虚拟屏

### XTerminal - 现代化终端管理工具

[XTerminal](https://www.terminal.icu/) 是一款现代化跨平台终端管理工具，专为需要管理多台服务器的开发者、运维工程师和系统管理员设计。

**主要功能：**
- SSH 终端：支持密码、秘钥、登录凭证等多种验证方式
- SFTP 文件传输：图形化文件浏览器，拖拽上传下载
- 端口转发：本地转发、远程转发、动态代理（SOCKS5）
- 本地终端：直接操作本机 Shell
- AI 助手：内置 AI 对话能力，命令解释与生成
- 服务器资源监控：CPU/内存/磁盘/网络实时监控

### Z Code - AI 编程平台

[Z Code](https://zcode-ai.com/cn) 是一个简单、快速、即时可用的 AI 编程平台，将最强大的 AI Agents 与现有工具链结合，让你在熟悉的流程中完成规划、编码、评审与上线。

**主要功能：**
- 全局理解代码库：跨仓库追踪上下文，为整条技术栈提供一致的代码理解能力
- 自动化代码评审：在创建 PR 之前就给出内联建议，提前发现风险和回归问题
- 无缝集成现有流程：与现有编辑器、任务系统和发布流水线兼容
- 实时协作：保持在技术前沿，让团队保持高效和稳健

### Quotio - AI 编程助手管理器

[Quotio](https://github.com/nguyenphutrong/quotio) 是一个原生的 macOS 菜单栏应用，用于统一管理多个 AI 账户（Claude、Gemini、OpenAI、Qwen、Antigravity 等），提供实时配额追踪和智能故障转移。

**主要功能：**
- 多提供商支持：Claude、Gemini、OpenAI Codex、Qwen、Vertex AI 等
- 实时仪表盘：监控请求流量、令牌使用和成功率
- 智能配额管理：可视化配额追踪和自动故障转移策略
- 菜单栏集成：快速访问服务器状态和配额概览
- 代理配置：自动配置 AI 编程工具（Claude Code、OpenCode 等）

### CodeBuddy - AI 智能编程助手

[CodeBuddy](https://www.codebuddy.ai/ide) 是一款强大的 AI 编程助手，提供智能代码补全和上下文感知的代码生成能力，帮助你更高效地完成编程任务。

**主要功能：**
- 智能代码补全：基于上下文实时生成代码建议
- 多语言支持：支持多种编程语言和框架
- 上下文感知代码生成：理解项目结构，生成高质量代码
- 实时代码分析：自动检测代码问题并提供优化建议
- AI 辅助调试：智能诊断错误并提供解决方案

### Cursor CLI - 终端 AI 编程智能体

[Cursor CLI](https://cursor.com/docs/cli)（命令 `agent` / `cursor-agent`）把 Cursor 编辑器里的 Agent 能力搬进终端，交互式会话与非交互模式两用。

**主要功能：**
- Agent / Plan / Ask 三种模式，与编辑器一致
- 非交互模式 `agent -p "..."`：脚本与 CI 自动化
- 会话管理：`agent ls` / `agent resume` / `--continue`
- Cloud Agent 移交：消息前加 `&`，网页/手机接着跑
- 沙箱控制与 sudo 密码安全传递

**安装（macOS arm64 / Linux，本 tap 的 Formula）：**

```bash
brew tap lz-lunzi/homebrew-buket
brew install cursor-cli
```

**安装（Windows，本 bucket）：**

```powershell
scoop bucket add mybucket https://github.com/lz-lunzi/homebrew-buket
scoop install cursor-cli
```

**安装（官方脚本，全平台，含 WSL / Intel Mac）：**

```bash
curl https://cursor.com/install -fsS | bash        # macOS / Linux / WSL
```

```powershell
irm 'https://cursor.com/install?win32=true' | iex   # Windows PowerShell
```

> Formula 只覆盖 macOS arm64 + Linux x86_64/arm64（官方仅提供这些 unix 构建）；
> Intel Mac 与 Windows 未在本 tap 收录的部分由官方安装脚本或
> `homebrew/cask/cursor-cli` 提供。CLI 身份数据在 `~/.config/cursor-agent`，
> 可用 `AGENT_CLI_CREDENTIAL_STORE=file` 改存文件而非系统 keychain。

### Pi Coding Agent + SoL-Pi - 高效的终端 AI 编码智能体

[Pi](https://github.com/earendil-works/pi) 是终端 AI 编码智能体。Pi 本体在 `homebrew/core` 有收录（版本滞后时本 tap 跟 npm latest），本 tap 另提供扩展 [SoL-Pi](https://github.com/NVlabs/SoL-Pi)（NVlabs 出品，减少重复模型轮次、上下文回放和超长日志读取）。

**安装：**

```bash
brew install lz-lunzi/buket/pi-coding-agent   # 本 tap：跟 npm latest（1.3.0）
# 或 brew install pi-coding-agent              # homebrew/core 版本（1.2.0，可能滞后）
brew install sol-pi                            # 本 tap：SoL-Pi 扩展源码
pi install "$(brew --prefix sol-pi)" --approve   # 注册到 Pi（写入 ~/.pi/agent/）
```

注册只需一次；`brew upgrade sol-pi` 后需重新执行 `pi install`。启用机制需写 `~/.pi/agent/sol-pi.json`，模板见 `$(brew --prefix sol-pi)/sol-pi.example.json`。

> 上游针对 pi `0.85.1` 测试，core 版本可能更新；加载失败请等上游适配。需要 Node.js ≥ 22.19。

### v2rayN - 多平台代理客户端

[v2rayN](https://github.com/2dust/v2rayN) 是一款支持多平台的 GUI 代理客户端，支持 Xray 和 sing-box 等核心。

**主要功能：**
- 多核心支持：支持 Xray core 和 sing-box core
- 跨平台：支持 Windows、Linux 和 macOS
- 多协议支持：VMess、VLESS、Trojan、Shadowsocks 等
- 内置规则：GeoIP 和 GeoSite 规则集
- 用户友好：图形化界面，操作简单

## 安装

1. 添加 tap 仓库：

```bash
brew tap lz-lunzi/homebrew-buket
```

2. 安装工具：

```bash
# 安装 ToDesk
brew install --cask todesk

# 安装 XTerminal
brew install --cask xterminal

# 安装 Z Code
brew install --cask z-code

# 安装 Quotio
brew install --cask quotio

# 安装 CodeBuddy
brew install --cask codebuddy

# 安装 v2rayN
brew install --cask v2rayn

# 安装 LiteLLM
brew install litellm
```

## Linux GNOME 桌面菜单集成（可选）

Ubuntu 的 `XDG_DATA_DIRS` 不包含 Homebrew 的 `share` 目录，因此 brew 装到
`$(brew --prefix)/share/applications` 的 `.desktop` 和图标不会出现在 GNOME 应用菜单。
本仓提供一个用户级脚本把它们软链进 `~/.local/share`，并附带 systemd 用户 unit，
以后 brew 装/升级桌面应用会自动重链。

一次性启用（无需 sudo）：

```bash
bash scripts/homebrew/link-desktop-apps.sh install-unit
```

| 子命令 | 作用 |
|---|---|
| `link` | 扫描所有 brew 桌面入口并软链（默认，`install-unit` 会先跑一次） |
| `unlink` | 只删除由本脚本创建并记入清单的软链 |
| `status` | 列出各入口状态与 systemd unit 状态 |
| `install-unit` | 先 `link`，再装 shim 与 systemd path+timer，实现自动重链 |
| `remove-unit` | 停用并删除 systemd unit，不影响已有桌面软链 |

全局选项：`--dry-run`（只打印操作）、`--quiet`（systemd service 内部使用）、`-h`。

行为说明：

- 不写死应用名，动态扫描所有安装 `.desktop` 的 formula（WorkBuddy、Orca、Edge、
  VS Code、CodeBuddy CN、Clash Verge 等）；软链目标指向 brew prefix 的稳定路径，
  不指向 Cellar 版本目录，升级后自动跟随。
- 创建 `~/.local/share/applications/brew-desktop-link.manifest` 记录本脚本创建的条目；
  只删除清单内的软链，用户已有的真实文件/软链一律不覆盖、不接管。
- 图标按 desktop 里的 `Icon=` 主题名精确匹配并软链到 `~/.local/share/icons/hicolor/`，
  不会全量覆盖系统图标；写绝对 `Icon=` 路径的应用（Orca / Edge / VS Code）无需处理。
- 若应用菜单暂时没刷新出来，先注销重登；Wayland 下不要 `killall gnome-shell`。
- 仓库移动后需重跑 `install-unit` 重建 `~/.local/bin/brew-desktop-link` shim。

## Tap 白名单（只允许本 tap）

本机把 Homebrew 第三方 tap 写死为**只允许 `lz-lunzi/homebrew-buket`**，其他一律禁止添加。两道闸：

1. **shell 层拦截**：`scripts/brew-tap-guard.sh` 包装 `brew`，`brew tap <其他>` 直接报错退出。
   在 `~/.zshrc` 里 source 即可生效：

   ```bash
   source "$HOME/Code/homebrew-buket/scripts/brew-tap-guard.sh"
   ```

2. **Homebrew trust 层**：`~/.homebrew/trust.json` 只保留 `lz-lunzi/buket` 的条目，
   未受信任的第三方 tap 公式不会被加载。

> 说明：`command brew tap ...` 或直接调用 `/opt/homebrew/bin/brew` 可绕过 shell 层，
> 但 trust 层仍会拦下第三方公式。

## 升级

```bash
# 升级 ToDesk
brew upgrade --cask todesk

# 升级 XTerminal
brew upgrade --cask xterminal

# 升级 Z Code
brew upgrade --cask z-code

# 升级 Quotio
brew upgrade --cask quotio

# 升级 CodeBuddy
brew upgrade --cask codebuddy

# 升级 v2rayN
brew upgrade --cask v2rayn

# 升级 LiteLLM
brew upgrade litellm
```

## 卸载

```bash
# 卸载 ToDesk
brew uninstall --cask todesk

# 卸载 XTerminal
brew uninstall --cask xterminal

# 卸载 Z Code
brew uninstall --cask z-code

# 卸载 Quotio
brew uninstall --cask quotio

# 卸载 CodeBuddy
brew uninstall --cask codebuddy

# 卸载 v2rayN
brew uninstall --cask v2rayn

# 卸载 LiteLLM
brew uninstall litellm
```

## 迁移到官方版本

当某个工具被官方 `homebrew/core` 或 `homebrew/cask` 接管后，本 tap 会自动标记为 `deprecate!`（弃用）并指向官方版本。运行 `brew upgrade` 或 `brew install` 时会看到提示：

```
==> otty (Otty)
Deprecated because it moved to homebrew/cask! It will be disabled on 2027-01-21.
Replacement:
  brew install --cask otty
```

迁移到官方版本（保留你的配置和数据）：

```bash
# 1. 卸载本 tap 版本
brew uninstall --cask otty

# 2. 安装官方版本（homebrew/cask 优先级高于第三方 tap，直接装即可）
brew install --cask otty
```

Formula 同理（去掉 `--cask`）：

```bash
brew uninstall litellm
brew install litellm
```

> 迁移后应用配置、数据文件不受影响，仅替换可执行文件。

### 当前已迁移到官方的包

| 包名 | 类型 | 官方位置 |
|------|------|---------|
| `otty` | Cask | `homebrew/cask/otty` |
| `codebuddy-cn` | Cask | `homebrew/cask/codebuddy-cn` |

完整列表见 [AUTO_UPDATE.md](AUTO_UPDATE.md#自动退役机制)。

## 其他工具

### LiteLLM - LLM API 统一接口库

[LiteLLM](https://github.com/BerriAI/litellm) 是一个开源 AI 网关，提供统一的接口来调用 100+ 个 LLM 提供商（OpenAI、Anthropic、Gemini、Bedrock、Azure 等），使用 OpenAI 格式。

**主要功能：**
- 统一 API：一个接口对接 100+ LLM，无需处理各提供商的 SDK 差异
- OpenAI 兼容：可直接替换提供商，无需改写代码
- Python SDK：直接在 Python 代码中集成
- Proxy Server：作为团队/组织的集中式服务部署
- 生产就绪：虚拟密钥、支出跟踪、防护栏、负载均衡、管理仪表板
- 8ms P95 延迟（1k RPS 下）

### Qoder CLI（示例）

这是 qoder CLI 的 Formula 示例，展示了如何创建 Homebrew Formula。注意：

- qoder CLI 官方 tap：`brew install qoderai/qoder/qodercli --cask`
- 实际使用时，请访问 [qoder.com/cli](https://qoder.com/cli) 获取官方安装方式

## 官方文档

- [ToDesk 官网](https://www.todesk.com/)
- [XTerminal 官网](https://www.terminal.icu/)
- [Z Code 官网](https://zcode-ai.com/cn)
- [Quotio GitHub](https://github.com/nguyenphutrong/quotio)
- [CodeBuddy 官网](https://www.codebuddy.ai/ide)
- [Cursor CLI 文档](https://cursor.com/docs/cli)
- [v2rayN GitHub](https://github.com/2dust/v2rayN)
- [Qoder CLI 文档](https://docs.qoder.com/cli)
- [LiteLLM GitHub](https://github.com/BerriAI/litellm)
- [LiteLLM 文档](https://docs.litellm.ai)
