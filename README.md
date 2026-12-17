<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**专为刘海屏 MacBook 打造的原生菜单栏 / 程序坞状态聚合、桌面小组件与 AI 编程额度工作台**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)
[![Website](https://img.shields.io/badge/Website-notchhub.jclab.asia-6366F1?style=flat-square)](https://notchhub.jclab.asia/)

**简体中文** · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[官方网站](https://notchhub.jclab.asia/) · [界面预览](#screenshots) · [核心特性](#features) · [安装与升级](#installation) · [隐私与遥测](#privacy) · [常见问题](#faq) · [Star History](#star-history)

</div>

---

## 为什么做 NotchHub？

带刘海的 MacBook 菜单栏空间寸土寸金，装几个常用工具图标就会被刘海遮挡。**NotchHub** 使用原生 **Swift 6 + SwiftUI + AppKit + WidgetKit** 构建，零外部第三方包依赖，稳态驻留仅约 **0.2% CPU**，将高频系统状态、硬件遥测、官方桌面小组件、快捷控制以及 **AI 编程工具 5 小时 / 周额度** 全部收纳进可自由安放于 **菜单栏或程序坞** 的实时图标与 `424×620` 宽幅工作台，并支持在线检查更新与隐私优先的匿名活跃统计。

---

<a id="screenshots"></a>
## 界面预览

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概览工作台" /><br/>
      <sub><b>概览</b>：算力实时折线 · AI 额度胶囊进度条 · 快捷控制与常亮定时</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="性能 240° 弧形仪表盘" /><br/>
      <sub><b>性能</b>：CPU P/E 核与 GPU 240° 弧形仪表盘 · 逐核柱图 · 进程排行</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 额度详情" /><br/>
      <sub><b>AI 额度</b>：5h / 周额度胶囊 · 耗尽预测 · 24 小时消耗柱状图</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="设备与电源" /><br/>
      <sub><b>设备</b>：电池功耗与健康 · Wi‑Fi / VPN · 多源蓝牙/AirPods 电量与音频</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/widgets-dock.png" width="780" alt="程序坞实时图标与 macOS 系统桌面小组件" /><br/>
  <sub><b>桌面小组件与程序坞</b>：4 款官方 WidgetKit 桌面小组件（兼容系统原生长按/避让）+ 程序坞实时动态图标</sub>
</p>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="原生 macOS 设置中心" /><br/>
  <sub><b>设置中心</b>：固定无遮挡顶栏 · 顶部浅/深色菜单栏实时预览 · 图标位置与主题定制</sub>
</p>

---

<a id="features"></a>
## 核心特性

- **菜单栏 & 程序坞双栖显示 + 自定义扩展条**
  - 支持 **仅菜单栏 / 仅程序坞 / 两处同时** 三种显示模式，选「仅程序坞」即可彻底释放刘海屏两侧菜单栏空间。
  - 原生程序坞 Squircle 实时图标（支持跟随系统 / 深色 / 浅色外观与异常告警角标），弹出面板智能适配顶部与底部（含自动隐藏程序坞）气泡箭头。
  - 菜单栏主图标支持 **经典紧凑三合一**、**现代胶囊** 与 **电量 + AI 双环** 3 种内核；自定义扩展条默认精简不占空间，可在全新交互式编辑器中一键选用预设或自由编排 30+ 系统与 AI Token（支持拖拽排序与 JSON 导入/导出）。

- **4 款 macOS 官方桌面小组件（WidgetKit Extension）**
  - 提供 **设备电量圆环 (2×2)**、**AI 额度看板 (2×2)**、**系统性能圆环 (2×2)** 与 **全能聚合看板 (4×2)**。
  - 与 macOS 原生「日历」「电池」等桌面小组件共享统一系统框架，支持拖动选中框、自动网格对齐与互斥避让，内置 3 步添加引导与一键刷新列表排障，点击小组件可直达对应标签页。

- **10 款 AI 编程工具 5h / 周额度与 Token 统计**
  - 默认开启 **Antigravity**、**Codex CLI** 与 **Claude Code**，并支持按需开启 **OpenClaw / 智谱**、**Qwen Code**、**Kimi Code**、**Trae / MarsCode**、**CodeBuddy**、**Qoder** 与 **OpenCode**（内置 DeepSeek、Qwen、Kimi、GLM、豆包、MiniMax 等模型费用估算）。
  - 统一展示带底边进度条的 **5 小时额度**、**周额度**、重置倒计时、最近 30 分钟消耗速率与预计耗尽时间、24 小时柱状分布及按模型/项目费用估算；顶部切换栏支持鼠标滚轮与拖拽横向滑动。

- **240° 弧形硬件工作台 & 快捷系统控制**
  - **性能**：CPU `P核/E核`（含逐核实时柱状图）与 GPU `渲染器/分块器/共享显存` 240° 开放弧形仪表盘、三段式内存结构条、60 秒「电老虎」高占用进程排行。
  - **设备**：多源融合 IOKit 附件电源 + HID + 系统蓝牙报表（与系统自带蓝牙外设及 AirPods 左/右耳/充电盒电量一致）、Wi‑Fi/VPN、双通道 CoreAudio 与屏幕常亮（`30m` / `1h` / `2h` / `一直`）、合盖不睡等快捷开关。

- **采样防呆节能保护、在线升级与隐私匿名统计**
  - **采样防呆**：提供 **准确优先 / 均衡模式（推荐）/ 性能优先 / 省电优先** 四档策略与防呆自定义（自动禁止后台快于前台），拔掉电源或开启低电量模式自动降频，面板关闭时自动跳过全量进程扫描。
  - **自动/手动检查更新 & 一键升级**：支持启动与定时自动检查更新，发现新版本时在面板顶部提示，支持实时进度下载、`SHA256` 校验并原地替换升级（完整保留现有 `config.json`）。
  - **隐私优先匿名统计**：**默认关闭**（首次安装提供显式开关，老版本升级自动关闭，Debug 构建屏蔽），服务端使用 `HMAC-SHA256` 单向假名化且不落盘 IP。详见 [隐私与遥测说明](docs/privacy-telemetry.md)。

---

### AI 数据来源与隐私说明

> **本地优先原则**：所有 AI 日志解析均在 **本机离线完成**，仅读取 `model`、`timestamp`、`usage`、`rate_limits` 等统计元数据，**绝不读取或保存任何对话正文与代码内容**。

| 工具 | 本地数据路径 | 额度计算方式 | 说明 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h 会话块 + 滚动 7 天（Free / Pro / Ultra 估算） | 默认开启；跳过 `transcript_full.jsonl` 与 `scratch/` |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **官方原值**（读取 `rate_limits.primary/secondary`） | 默认开启；自动拆分 `cached_input_tokens` 防止重复计入 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h 块本地估算（Pro / Max 5x / Max 20x） | 默认开启；同 `message.id` 去重（官方 OAuth 接口默认关闭） |
| **OpenClaw / Qwen / Kimi / Trae / CodeBuddy / Qoder / OpenCode** | `~/.openclaw`、`~/.qwen`、`~/.kimi*`、`~/.trae`、`~/.codebuddy`、`~/.qoder`、`~/.local/share/opencode` | 5h 会话块 + 滚动 7 天（标准 / 专业 / 旗舰估算） | 默认关闭，可在设置「AI 额度」按需开启；支持 DeepSeek/Qwen/Kimi/GLM 等模型单价 |

---

<a id="installation"></a>
## 安装与升级指南

### 方式一：下载官方最新安装包（推荐）

1. 下载最新 **`v1.1.0`** 安装包：前往 [**GitHub Releases 页面**](https://github.com/jingchao920315/NotchHub/releases/latest) 下载 `NotchHub-1.1.0-arm64.dmg`（或 `.zip`）。
2. 将 `NotchHub.app` 拖入 `Applications`（应用程序）文件夹。
3. **首次运行放行（未公证开源软件说明）**：
   本项目为个人开源自签应用。若首次启动提示“无法验证开发者”或“已损坏”，在终端执行一次即可：
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   或在 **系统设置 → 隐私与安全性** 底部点击 **“仍要打开”**。
4. **后续版本升级**：安装 `v1.0.0+` 后，可通过面板顶部更新横幅、右键菜单「检查更新…」或 **设置 → 监控、告警与通用 → 软件更新** 一键在线校验升级。

### 方式二：从源码编译与本地打包

前置要求：macOS 14.0+ (`Apple Silicon arm64`)、Xcode 16+ / Swift 6+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
brew install xcodegen
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# 运行全套单元测试
cd Packages/NotchKit && swift test && cd ../..

# 一键构建 Release 版 .app（自动注入生产标并打包 DMG / ZIP / SHA256）
./scripts/build-release.sh 1.1.0
```

---

## 快捷键与权限说明

| 快捷键 | 作用域 | 功能 |
| :--- | :--- | :--- |
| `⌥⌘S` | 全局（可在设置关闭） | 呼出 / 收起 NotchHub 工作台 |
| `⌘1` ~ `⌘4` | 工作台打开时 | 切换 **概览 / 性能 / AI 额度 / 设备** 标签页 |
| `⌘R` | 工作台打开时 | 立即刷新全部系统与 AI 用量数据 |
| `⌘,` | 工作台打开时 | 打开设置窗口 |
| `Esc` | 工作台打开时 | 收起工作台（含置顶状态） |

NotchHub 仅在启用对应能力时向系统申请最小权限（全部可选）：
- **定位权限**：仅用于读取当前连接的 Wi‑Fi SSID（macOS 14+ 系统限制）。
- **蓝牙权限**：读取已配对蓝牙外设与 AirPods 耳机电量。
- **自动化权限（System Events）**：仅在点击「深色模式」快捷开关时使用。
- **管理员授权**：仅在主动触发「合盖不睡」「低电量/高电量模式」时通过系统标准弹窗调用 `pmset`。

---

## 架构概览

```mermaid
flowchart LR
    subgraph App["NotchHub.app（SwiftUI + AppKit）"]
        Bar["StatusItem & Dock<br/>菜单栏与程序坞双栖图标"]
        Panel["PanelController<br/>自适应气泡工作台 + 升级横幅"]
        Settings["SettingsView<br/>无标题顶栏 + 采样防呆设置"]
        Ext["NotchHubWidgets.appex<br/>4 款官方 WidgetKit 桌面小组件"]
    end
    subgraph Kit["NotchKit（零第三方依赖 SPM）"]
        Sys["SystemKit<br/>IOKit / CoreWLAN / CoreAudio"]
        AI["AIUsageKit<br/>Antigravity / Codex / Claude 解析"]
        Core["CoreModel<br/>MetricsStore / Telemetry / Updater"]
        WShared["WidgetShared<br/>跨进程小组件快照与视图"]
    end
    Sys & AI --> Core --> Bar & Panel & Settings
    Core --> WShared --> Ext
```

```text
NotchHub/
├── project.yml                         # XcodeGen 工程与 WidgetKit 扩展描述
├── scripts/
│   ├── build-release.sh                # 一键构建 Release + DMG / ZIP / SHA256
│   └── publish-release.sh              # 一键上传最新版安装包至更新服务端
├── server/                             # 独立 Python 3.11 + SQLite 遥测与发版服务
├── App/
│   ├── Dock/                           # 原生 Squircle 程序坞图标渲染与控制器
│   ├── MenuBar/                        # 3 种菜单栏主图标与自定义 Token 实例
│   ├── Panel/                          # DesignSystem、自适应气泡面板与 4 标签页
│   ├── Settings/                       # 原生 Grouped Form 设置中心与小组件画廊
│   ├── Widgets/                        # WidgetSyncController（原子快照同步）
│   └── Support/                        # 全局热键、刘海检测与首次隐私引导
├── Widgets/                            # macOS 系统桌面小组件扩展（WidgetKit）
└── Packages/NotchKit/
    ├── Sources/{SystemKit,AIUsageKit,CoreModel,WidgetShared}/
    └── Tests/{SystemKitTests,AIUsageKitTests,CoreModelTests}/
```

---

<a id="privacy"></a>
## 隐私与匿名统计

NotchHub 始终坚持**本地读取、隐私优先**：
- 所有硬件遥测与 AI 用量解析均在 **本机离线运行**，不读取或上传任何对话正文、源代码、账号信息、Wi‑Fi 密码或钥匙串凭据。定位权限仅用于可选读取当前 Wi‑Fi 名称，蓝牙与自动化权限仅在启用对应能力时请求。
- **匿名活跃统计默认关闭**：全新安装会在首次引导窗口询问（默认关闭），只有当你主动开启开关并点击「完成并开始使用」或「自定义设置」后才会上报；直接关闭引导窗口则保留「未决定」状态，下次启动继续询问。从旧版本升级默认保持关闭；随时可在 **设置 → 外观与图标位置** 或 **隐私与匿名统计** 重新打开新手引导（重开引导绝不会自动开启统计）。
- 心跳仅含随机 `install_id`、应用/系统版本、语言与图标位置，不含个人或硬件标识；服务端使用 `HMAC-SHA256` 假名化且不落盘 IP。完整说明见 [**遥测与隐私说明**](docs/privacy-telemetry.md)。

---

<a id="faq"></a>
## 常见问题（FAQ）

<details>
<summary><b>首次打开提示“已损坏，无法打开”或“无法验证开发者”怎么办？</b></summary>
<br/>
NotchHub 为个人开源项目，尚未接入付费 Apple Developer 公证。下载解压或拖入 `/Applications` 后，在终端执行一次：

```bash
xattr -cr /Applications/NotchHub.app
```

即可清除隔离属性正常启动，或前往 **系统设置 → 隐私与安全性** 点击 **“仍要打开”**。
</details>

<details>
<summary><b>如何在桌面添加 NotchHub 的官方桌面小组件？</b></summary>
<br/>
安装运行 `NotchHub.app` 后，在 macOS 桌面空白处点击鼠标右键 → 选择 **「编辑小组件…」** → 搜索 `NotchHub`，即可将 **设备电量圆环**、**AI 额度看板**、**系统性能圆环** 或 **全能聚合看板** 拖放至桌面，并能与系统原生小组件自动对齐让位。
</details>

<details>
<summary><b>匿名活跃统计会默认开启或上传我的隐私信息吗？</b></summary>
<br/>
**不会。** 匿名统计默认处于关闭状态；老版本升级后也会保持关闭。开启后每 20 小时最多仅发送一次随机 UUID、版本、macOS 版本、架构、语言和图标位置，服务端采用 `HMAC-SHA256` 假名化且不落盘 IP。完整规范见 [docs/privacy-telemetry.md](docs/privacy-telemetry.md)。
</details>

<details>
<summary><b>AI 额度统计会上传我的对话内容或源代码吗？</b></summary>
<br/>
不会。所有解析均在本机离线运行，只提取会话日志中的时间戳、模型名称、Token 用量与 `rate_limits` 数值，绝不读取、保存或上传任何对话正文及代码片段。
</details>

<details>
<summary><b>是否支持 Intel 芯片 Mac 或旧版 macOS？</b></summary>
<br/>
当前预编译 Release 版本仅针对 **Apple Silicon (`arm64`)** 与 **macOS 14.0+** 构建（依赖 P/E 核心拓扑、Apple Silicon 功耗传感器与桌面 WidgetKit 特性）。Intel Mac 或旧版系统可自行参考 `project.yml` 调整部署目标测试编译。
</details>

---

## 参与贡献

欢迎提交 Issue 或 Pull Request 完善功能、修复问题或补充更多语言本地化文档：
- 贡献指南：[CONTRIBUTING.md](CONTRIBUTING.md)
- 更新日志：[CHANGELOG.md](CHANGELOG.md)
- 隐私与遥测说明：[docs/privacy-telemetry.md](docs/privacy-telemetry.md)

---

<a id="star-history"></a>
## Star History

<a href="https://www.star-history.com/#jingchao920315/NotchHub&type=date&legend=top-left">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date" />
    <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=jingchao920315/NotchHub&type=Date" />
  </picture>
</a>

---

## 开源协议

- 本项目基于 [**Apache License 2.0**](LICENSE) 开源，附加声明见 [NOTICE](NOTICE)。
