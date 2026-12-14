<div align="center">

<img src="docs/assets/app-icon.png" width="120" height="120" alt="NotchHub App Icon" />

# NotchHub

**专为刘海屏 MacBook 打造的原生菜单栏状态聚合与 AI 编程额度工作台**

[![macOS](https://img.shields.io/badge/macOS-14.0%2B-111827?style=flat-square&logo=apple&logoColor=white)](https://www.apple.com/macos/)
[![Apple Silicon](https://img.shields.io/badge/Apple%20Silicon-arm64-6366F1?style=flat-square)](https://support.apple.com/116943)
[![Swift](https://img.shields.io/badge/Swift-6.0-F05138?style=flat-square&logo=swift&logoColor=white)](https://swift.org)
[![Release](https://img.shields.io/github/v/release/jingchao920315/NotchHub?style=flat-square&color=818CF8)](https://github.com/jingchao920315/NotchHub/releases)
[![Downloads](https://img.shields.io/github/downloads/jingchao920315/NotchHub/total?style=flat-square&color=0EA5E9)](https://github.com/jingchao920315/NotchHub/releases)
[![Stars](https://img.shields.io/github/stars/jingchao920315/NotchHub?style=flat-square&color=F59E0B)](https://github.com/jingchao920315/NotchHub/stargazers)
[![License](https://img.shields.io/badge/License-Apache--2.0-10B981?style=flat-square)](LICENSE)

**简体中文** · [繁體中文](README.zh-Hant.md) · [English](README.en.md) · [日本語](README.ja.md) · [한국어](README.ko.md) · [Français](README.fr.md) · [Español](README.es.md) · [Русский](README.ru.md)

[界面预览](#screenshots) · [核心特性](#features) · [安装指南](#installation) · [常见问题](#faq) · [Star History](#star-history)

</div>

---

## 为什么做 NotchHub？

带刘海的 MacBook 菜单栏空间寸土寸金，装几个常用工具图标就会被刘海遮挡。**NotchHub** 使用原生 **Swift 6 + SwiftUI + AppKit** 构建，零外部第三方包依赖，稳态驻留仅约 **0.2% CPU**，将高频系统状态、硬件遥测、系统快捷控制以及 **AI 编程工具 5 小时 / 周额度** 全部收纳进一个紧凑图标与 `424×620` 宽幅工作台。

---

<a id="screenshots"></a>
## 界面预览

<table>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/overview.png" width="380" alt="概览工作台" /><br/>
      <sub><b>概览</b>：算力实时折线 · AI 额度条 · 2 列快捷控制与常亮定时</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/performance.png" width="380" alt="性能饼图" /><br/>
      <sub><b>性能</b>：CPU P/E 核与 GPU 饼状图 · 三段式内存结构 · 进程管理</sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="50%">
      <img src="docs/assets/ai-quota.png" width="380" alt="AI 额度详情" /><br/>
      <sub><b>AI 额度</b>：5h / 周额度 · 耗尽预测 · 24 小时消耗柱状图</sub>
    </td>
    <td align="center" width="50%">
      <img src="docs/assets/devices.png" width="380" alt="设备与电源" /><br/>
      <sub><b>设备</b>：电池功耗与健康 · Wi‑Fi / VPN · AirPods 三段电量与音频</sub>
    </td>
  </tr>
</table>

<p align="center">
  <img src="docs/assets/settings.png" width="780" alt="原生 macOS 设置中心" /><br/>
  <sub><b>设置中心</b>：顶部浅/深色菜单栏实时预览 · 3 种主图标画廊 · 5 套低饱和主题色盘</sub>
</p>

---

<a id="features"></a>
## 核心特性

- **三种菜单栏主图标样式 + 自定义扩展条**
  - **经典紧凑三合一**（默认）：顶部电量圆弧 + 中心 Wi‑Fi/耳机信号（夜间模式高对比配色）+ 底部音量微条。
  - **现代胶囊**：圆角胶囊内含电量竖条、百分比、状态符号与 AI 额度指示圆点。
  - **电量 + AI 双环**：外环实时系统电量，内环映射当前最高活跃 AI 工具的 5 小时额度。
  - 支持自由编排多个扩展条（单行 / 双行 / 上大下小 / 上小下大）及 `{CPU 占用}` `{AGY 5h}` `{Codex 5h}` `{Claude 5h}` 等 23 种 Token，配置可导入/导出。

- **AI 编程工具 5h / 周额度与 Token 统计**
  - 支持 **Antigravity**、**Codex CLI** 与 **Claude Code**。
  - 实时追踪 **5 小时额度**、**周额度**、重置倒计时、最近 30 分钟消耗速率与预计耗尽时间、24 小时柱状分布以及按模型/项目费用估算。
  - 采用零数组分配按字节流式扫描与文件 `mtime+size` 增量缓存，数百个会话日志冷扫描仅数秒完成。

- **符合 macOS HIG 的 4 标签 Bento 工作台**
  - **概览**：CPU/GPU 实时折线、内存与存储进度、AI 额度脉冲条、2 列快捷控制胶囊（内置 **屏幕常亮 30m / 1h / 2h / 一直** 定时条）。
  - **性能**：CPU `P核 / E核` 实心饼状图、GPU `渲染器 / 分块器 / 共享显存` 实心饼状图、三段式内存结构条、60 秒「电老虎」高占用进程排行（悬停可一键退出/强退）。
  - **AI 额度**：今日/本周汇总、三工具分段看板、24h 柱状图与模型分布。
  - **设备**：电池电压/电流/温度/循环次数/健康度/系统功耗、Wi‑Fi 与 TUN/VPN 隧道状态、蓝牙与 AirPods 三段电量、双通道音频控制台。
  - 支持 **钉住置顶（Pin）** 挂在副屏长期盯盘。

- **5 套 Linear / Raycast / Nord 低饱和主题色盘**
  - 内置 **Linear 暮蓝**（默认）、**香槟暖金**、**鼠尾草绿**、**北欧冰蓝**、**极简石墨**，配合分层深曜石/瓷白毛玻璃表面，告别刺眼默认系统蓝。

- **刘海防遮挡感知 & 智能告警**
  - 自动检测 `NSScreen.auxiliaryTopRightArea` 剩余空间并在紧张时提醒；支持 CPU 高温、严重内存压力、磁盘低空间、蓝牙外设低电量及 AI 额度到达阈值 / 重置时的桌面通知。

### AI 数据来源与隐私说明

> **本地优先原则**：所有解析均在 **本机离线完成**，仅读取 `model`、`timestamp`、`usage`、`rate_limits` 等统计元数据，**绝不读取或保存任何对话正文与代码内容**。

| 工具 | 本地数据路径 | 额度计算方式 | 说明 |
| :--- | :--- | :--- | :--- |
| **Antigravity** | `~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl` | 5h 会话块 + 滚动 7 天（Free / Pro / Ultra 估算） | 跳过 `transcript_full.jsonl` 与 `scratch/`，包含 Gemini / Claude 模型等值费用 |
| **Codex CLI** | `~/.codex/sessions/**/*.jsonl` | **官方原值**（读取 `rate_limits.primary/secondary`） | 自动拆分 `cached_input_tokens` 防止重复计入，忽略 `null` 空样本 |
| **Claude Code** | `~/.claude/projects/**/*.jsonl` | 5h 块本地估算（Pro / Max 5x / Max 20x） | 对流式同 `message.id` 保留最大 token 值；可选在设置中开启读取钥匙串调用 OAuth 官方接口（默认关闭） |

---

<a id="installation"></a>
## 安装指南

### 方式一：直接下载 DMG 安装包（推荐）

1. 前往 [**Releases 页面**](https://github.com/jingchao920315/NotchHub/releases) 下载最新的 `NotchHub-<version>-arm64.dmg`（或 `.zip`）。
2. 双击打开 DMG，将 `NotchHub.app` 拖入 `Applications`（应用程序）文件夹。
3. **首次运行放行（未公证开源软件说明）**：
   本项目为开源免费自签应用（未购买 Apple 开发者公证证书）。如果首次打开提示“无法验证开发者”或“已损坏”，请在终端执行一次：
   ```bash
   xattr -cr /Applications/NotchHub.app
   open /Applications/NotchHub.app
   ```
   或在 **系统设置 → 隐私与安全性** 底部点击 **“仍要打开”**。

### 方式二：从源码编译与本地打包

前置要求：macOS 14.0+ (`Apple Silicon arm64`)、Xcode 16+ / Swift 6+、[XcodeGen](https://github.com/yonaskolb/XcodeGen)。

```bash
# 安装 XcodeGen（如尚未安装）
brew install xcodegen

# 克隆仓库
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# 运行核心单元测试
cd Packages/NotchKit && swift test && cd ../..

# 一键构建 Release 版 .app、.dmg 与 .zip（输出至 dist/）
./scripts/build-release.sh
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

NotchHub 仅在你使用对应功能时向系统申请最小权限（全部可跳过）：
- **定位权限**：仅用于读取当前连接的 Wi‑Fi SSID（macOS 14+ 系统限制）。
- **蓝牙权限**：用于读取已配对蓝牙外设与耳机电量。
- **自动化权限（System Events）**：仅在点击「深色模式」快捷开关时使用。
- **管理员授权**：仅在主动点击「合盖不睡」「低电量/高电量模式」时通过系统标准弹窗调用 `pmset`。

---

## 架构概览

```mermaid
flowchart LR
    subgraph App["NotchHub.app（不沙盒 · SwiftUI + AppKit）"]
        Bar["StatusItemController<br/>原生 NSImage 菜单栏渲染"]
        Panel["PanelController<br/>424×620 四标签工作台 + Pin"]
        Settings["SettingsView<br/>Grouped Form + 实时预览"]
    end
    subgraph Kit["NotchKit（零第三方依赖 SPM）"]
        Sys["SystemKit<br/>IOKit / CoreWLAN / CoreAudio / rusage"]
        AI["AIUsageKit<br/>Antigravity / Codex / Claude 解析聚合"]
        Core["CoreModel<br/>MetricsStore / ConfigStore / AlertEngine"]
    end
    Sys & AI --> Core --> Bar & Panel & Settings
```

```text
NotchHub/
├── project.yml                         # XcodeGen 工程描述
├── scripts/build-release.sh            # 一键编译 Release + 生成 DMG / ZIP / SHA256
├── .github/workflows/                  # CI 与打 Tag 自动发布 Release 工作流
├── App/
│   ├── MenuBar/                        # 3 种菜单栏主图标与自定义 Token 实例绘制
│   ├── Panel/                          # DesignSystem、PanelController 与 4 个 Bento 标签页
│   ├── Settings/                       # 原生 macOS Grouped Form 设置页与实时预览条
│   └── Support/                        # 全局热键（Carbon）与刘海空间感知
└── Packages/NotchKit/
    ├── Sources/{SystemKit,AIUsageKit,CoreModel}/
    └── Tests/{SystemKitTests,AIUsageKitTests,CoreModelTests}/
```

---

<a id="faq"></a>
## 常见问题（FAQ）

<details>
<summary><b>首次打开提示“已损坏，无法打开”或“无法验证开发者”怎么办？</b></summary>
<br/>
NotchHub 为个人开源项目，目前使用本地 Ad-hoc 签名打包，尚未加入付费 Apple Developer 公证流程。下载解压或拖入 `/Applications` 后，在终端执行：

```bash
xattr -cr /Applications/NotchHub.app
```

即可清除隔离属性正常启动，或前往 **系统设置 → 隐私与安全性** 点击 **“仍要打开”**。
</details>

<details>
<summary><b>AI 额度统计会上传我的对话内容或源代码吗？</b></summary>
<br/>
不会。所有解析均在本机离线运行，只提取会话日志中的时间戳、模型名称、Token 用量与 `rate_limits` 数值，绝不读取、保存或上传任何对话正文及代码片段。Claude Code 的 OAuth 官方额度开关默认关闭，仅在用户主动启用时才访问官方接口。
</details>

<details>
<summary><b>为什么读取 Wi‑Fi 名称（SSID）会请求“定位”权限？</b></summary>
<br/>
自 macOS 14 (Sonoma) 起，Apple 出于隐私策略将 `CoreWLAN` 的 `SSID()` 与 `BSSID()` 纳入定位权限管控。如果拒绝授权，NotchHub 仍会正常显示网络连接状态与实时网速，仅隐藏具体 Wi‑Fi 名称。
</details>

<details>
<summary><b>是否支持 Intel 芯片 Mac 或旧版 macOS？</b></summary>
<br/>
当前预编译 Release 版本仅针对 **Apple Silicon (`arm64`)** 与 **macOS 14.0+** 构建（依赖 P/E 核心拓扑、Apple Silicon 功耗传感器与 SwiftUI 新特性）。Intel Mac 或旧版系统可自行参考 `project.yml` 调整部署目标测试编译。
</details>

---

## 参与贡献

欢迎提交 Issue 或 Pull Request 完善功能、修复问题或补充更多语言本地化文档：
- 贡献指南：[CONTRIBUTING.md](CONTRIBUTING.md)
- 更新日志：[CHANGELOG.md](CHANGELOG.md)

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

## 开源协议与致谢

- 本项目基于 [**Apache License 2.0**](LICENSE) 开源，附加声明见 [NOTICE](NOTICE)。
- 灵感致谢：
  - 状态栏图标多维聚合思路与多语言文档排版参考了开源项目 [Status Trio](https://github.com/lingyired/status-trio)（Apache-2.0）。
  - Claude Code 5 小时会话块切分启发自 [ccusage](https://github.com/ryoppippi/ccusage)。
  - 界面分层与低饱和配色参考了 Linear、Raycast 与 Nord 视觉规范。
