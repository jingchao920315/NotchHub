# Changelog

All notable changes to **NotchHub** will be documented in this file.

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
