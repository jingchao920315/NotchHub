# 参与贡献 NotchHub

感谢关注并参与 NotchHub！本项目采用 **Apache License 2.0** 开源协议。

## 本地开发环境要求

- macOS 14.0+（推荐在 Apple Silicon M1–M5 上运行与调试）
- Xcode 16+ / Swift 6.0+
- [XcodeGen](https://github.com/yonaskolb/XcodeGen)（`brew install xcodegen`）

## 拉取与构建

```bash
git clone https://github.com/jingchao920315/NotchHub.git
cd NotchHub

# 1. 运行核心模块单元测试（SystemKit / AIUsageKit / CoreModel）
cd Packages/NotchKit && swift test && cd ../..

# 2. 生成 Xcode 工程并编译
xcodegen generate
open NotchHub.xcodeproj
```

或使用打包脚本一键构建 Release DMG：

```bash
./scripts/build-release.sh
```

## 目录约定

| 目录 | 职责 |
| :--- | :--- |
| `Packages/NotchKit/Sources/SystemKit` | 系统指标采集与私有 API 封装（动态 `dlsym` + 安全降级） |
| `Packages/NotchKit/Sources/AIUsageKit` | AI 编程工具日志解析、增量缓存、5h/周聚合与单价估算 |
| `Packages/NotchKit/Sources/CoreModel` | 状态仓库 `MetricsStore`、配置持久化 `ConfigStore` 与告警引擎 |
| `App/` | macOS 菜单栏渲染、工作台界面与原生设置窗口 |

## 提交规范

- 保持 `SystemKit` 私有符号仅在 `dlsym` 解析失败时返回 `nil` 并降级，避免任何系统版本升级崩溃。
- 提交 PR 前请确保 `swift test` 与 `xcodebuild` 均通过，且不包含本地敏感路径或用户日志样本。
