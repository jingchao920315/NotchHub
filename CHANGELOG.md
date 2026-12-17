# Changelog

All notable changes to **NotchHub** will be documented in this file.

## [1.1.0] - 2026-12-17

### Added
- **多款国内与本地 AI Coding Agent 监控**：新增支持 `OpenClaw / 智谱`、`Qwen Code`、`Kimi Code`、`Trae / MarsCode`、`CodeBuddy`、`Qoder` 与 `OpenCode`（统一合并展示在「AI 模型与 Agent」列表，新增 7 项默认关闭可按需开启），内置 DeepSeek、Qwen、Kimi、GLM / 智谱、豆包、MiniMax、混元、阶跃与文心等模型等值费用估算；桌面小组件与概览页动态展示当前活跃 AI 工具。
- **AI 模型胶囊栏鼠标/触控板全向滑动**：AI 额度页顶部模型切换栏新增 `HorizontalWheelScrollView`，支持鼠标垂直滚轮自动转横向滚动（同时阻断外层面板误滚动）、原生横向滚轮/触控板双指滑动及鼠标左键按住拖拽。
- **桌面小组件 3 步可视化引导与排障**：新增 `WidgetSetupGuideView`（接入桌面小组件设置页与新手引导），提供「复制 NotchHub」「露出桌面」及「刷新小组件列表」一键排障。

### Changed
- **菜单栏扩展条默认清空 + 交互式元素编辑器重构**：开箱默认不启用菜单栏扩展条；全新编辑器提供空态预设画廊、流式元素胶囊、悬停排序/删除微控件、拖拽调整以及分类搜索指标库（30+ 系统与 AI Token）。
- **设置与引导文案精简**：去除界面中的实现技术术语与冗长副标题，文案更加直观精炼。

## [1.0.1] - 2026-12-16

### Fixed
- **修复新安装启动时的通知权限回调闪退**：将 `AppDelegate.setupNotifications()` 改用 Swift 原生 `async` 重载并在 `Task.detached` 中请求 `UNUserNotificationCenter` 授权，同时将 `CLLocationManagerDelegate` 回调标记为 `nonisolated`，彻底消除 Swift 6 `@MainActor` 隔离断言在系统后台回调队列触发的 `SIGTRAP` 崩溃。
- **修复调节音量偶发崩溃**：将 `AudioController` 回调及 `DownloadProgressDelegate` 完成闭包标记为 `@Sendable` 并在私有串行队列保护状态下调度回主队列，增加属性可写校验，避免 CoreAudio 后台队列隔离崩溃。

### Added & Improved
- **设置顶栏更新按钮与实时速率胶囊**：有新版本时设置窗口右上角展示主题色升级按钮，下载中渲染 `UpdateProgressCapsuleView`（百分比 + 实时速率 `MB/s`）。
- **新手引导隐私图标升级**：内置定制渲染的 `PrivacyTelemetryIcon` 高清资源图标并优化引导开关说明体验。

## [1.0.0] - 2026-12-15

### Added
- **菜单栏 / 程序坞双栖显示与 Dock 实时图标**：支持「仅菜单栏」「仅程序坞」「两处同时」切换，释放刘海屏两侧菜单栏空间；原生程序坞 Squircle 图标随设备状态实时重绘，内置深/浅色跟随、异常角标、右键快捷操作与自动隐藏程序坞自适应下气泡箭头。
- **macOS 原生桌面小组件（WidgetKit Extension）**：新增 4 款官方系统桌面小组件——**设备电量圆环 (2×2)**、**AI 额度看板 (2×2)**、**系统性能圆环 (2×2)** 与 **全能聚合看板 (4×2)**，支持桌面自由摆放并与系统原生小组件自动对齐、互斥让位，支持深度链接直达对应标签页。
- **采样频率防呆与自动节能保护**：新增 4 档防呆预设（`准确优先`、`均衡模式`、`性能优先`、`省电优先`）与带合法范围约束的自定义模式（强制后台间隔不快于前台）；支持拔掉电源或开启低电量模式自动降频、后台关闭面板自动跳过进程扫描。
- **版本更新判断与一键原子升级**：对接独立自托管更新服务，支持启动与定时自动检查更新、主面板新版本升级横幅、菜单栏/程序坞/设置页手动检查更新，以及应用内下载进度、SHA256 强制校验、原地替换升级并保留 `config.json`。
- **隐私优先的匿名活跃统计**：参考 [Status Trio 隐私与遥测规范](https://github.com/lingyired/status-trio/blob/main/docs/privacy-telemetry.md)，首次启动引导明确可选且默认关闭、旧版升级用户自动保持关闭、Debug 构建禁止发送；服务端使用密钥 `HMAC-SHA256` 单向假名化 `install_id`、不落盘来源 IP、365 天自动清理日活记录，详见 [docs/privacy-telemetry.md](docs/privacy-telemetry.md)。
- **发布同步脚本**：新增 `scripts/publish-release.sh` 与独立 Python 3.11 + SQLite 后端 `server/notchhub_server.py`（仅保留最新一版安装包）。

### Changed
- **硬件仪表盘视觉升级**：CPU `P核/E核` 与 GPU `渲染器/分块器/共享显存` 升级为 **240° 开放弧形仪表盘 + 逐核心柱状图**。
- **AI 额度视觉升级**：概览页、AI 额度页与桌面小组件统一采用带底边进度条的圆角胶囊徽章（`QuotaWindowBadge`）。
- **蓝牙电量精度提升**：融合 IOKit 电源附件源（`IOPSCopyPowerSourcesByType`）、HID 外设电量与系统蓝牙报告，与系统「电池」小组件读数保持一致，支持 AirPods 左/右耳/充电盒独立电量。
- **设置窗口体验重构**：采用无标题 38pt 固定顶栏、最左侧 `sidebar.left` 折叠按钮与内容区独立裁剪，消除滚动遮挡与重叠。

## [0.1.0] - 2026-12-14

### Added
- **菜单栏聚合引擎**：原生 `NSStatusBarButton.image` 高清渲染，提供「经典紧凑三合一」「现代胶囊」「电量 + AI 双环」三种主图标样式，支持自定义 Token 扩展条与 4 种排版布局（单行/双行/上大下小/上小下大）。
- **macOS HIG 四标签工作台**：`概览 · 性能 · AI 额度 · 设备` 四标签单窗面板，支持置顶钉住（Pin）、`⌘1`–`⌘4` 切换、`⌘R` 刷新、`⌘,` 打开设置与 `⌥⌘S` 全局热键呼出。
- **AI 编程工具 5h / 周额度统计**：
  - **Antigravity**：扫描本地 `transcript.jsonl`，计算 5 小时块、滚动周额度、24h 分布与 Gemini/Claude 模型等值费用。
  - **Codex CLI**：增量解析 `token_count`，直读官方 5 小时与周额度百分比及重置倒计时。
  - **Claude Code**：本地会话去重与 5h 块估算，并提供可选非公开 OAuth 官方额度开关（默认关闭）。
- **系统遥测与控制**：CPU（P/E 核饼状图）、GPU（渲染器/分块器/共享显存饼状图）、三段式内存结构条、PMU/NAND 温度、电池遥测、Wi‑Fi/VPN、蓝牙/AirPods 三段电量、CoreAudio 音量、60 秒「电老虎」进程排行（支持退出/强退）、屏幕常亮（支持 30m/1h/2h/一直 定时）、合盖不睡、深色模式、夜览、锁屏、刘海防遮挡感知及阈值告警通知。
- **发布自动化**：提供 `scripts/build-release.sh` 本地 DMG/ZIP 打包脚本及 GitHub Actions CI / Release 工作流。
