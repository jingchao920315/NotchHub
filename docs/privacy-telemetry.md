# NotchHub 遥测与隐私说明

NotchHub 支持向自托管第一方服务端点 `https://notchhub.jclab.asia/v1/ping` 发送低频、匿名的活跃心跳，用于估算大致装机规模以及在用的应用版本、macOS 版本、界面语言与图标显示位置分布。**该功能绝不记录点击、界面切换、工作台打开次数、AI 用量或任何个人使用行为。**

## 你的选择权（默认关闭）

- **全新安装**：初次启动时，新用户引导会介绍实时图标与核心交互，并提供「开启匿名活跃统计」选项，**开关默认为关闭**。只有当你主动开启开关并点击 **「完成并开始使用」** 或 **「自定义设置」** 后，客户端才会允许发送心跳。如果直接关闭引导窗口，选择将保留为「未决定」状态，下次启动时再次询问。你随时可在 **设置 → 监控、告警与通用 → 隐私与匿名统计** 中更改，也可从 **设置 → 外观与图标位置** 或 **隐私与匿名统计** 随时重新查看新手引导（**重新打开引导绝不会自动开启统计**）。
- **从旧版本升级**：若此前已安装过不包含遥测配置的旧版 NotchHub，升级后**默认保持关闭**，不会在后台静默开启。
- **非正式构建拦截**：本地开发或调试（`Debug`）构建，以及未携带正式发布流水线注入标记（`NotchHubTelemetryProduction`）的二进制包，均禁止发送任何心跳。
- **关闭与记录延续**：关闭匿名统计会立即停止未来的所有心跳，但不会追溯删除服务端此前已接收的记录。客户端在本地保留随机生成的 `install_id` 与发送时间戳，因此若日后重新开启，将延续同一匿名安装记录而非重复计入新装机量。

## 心跳包含的内容

JSON 请求包含以下必填字段：

| 字段 | 含义 |
|---|---|
| `schema_version` | 载荷格式版本（固定为 `1`） |
| `app_id` | 应用标识符（固定为 `notchhub`） |
| `install_id` | 首次安装生成的随机 UUID，在应用更新与开关切换期间保持不变 |
| `app_version` | 当前应用版本号（例如 `1.0.0`） |

客户端还可能附带应用构建号（`app_build`）、`os_name`（`macOS`）及主次版本号（`os_version`）、CPU 架构（`arch`，如 `arm64` 或 `x86_64`）、分发渠道（`distribution`，固定为 `direct`）、规范化后的系统首选语言（`os_language`）、应用展示语言（`app_language`，当前为 `zh-Hans`）以及图标位置（`icon_location`，`menuBar` / `dock` / `both`）。空值或非法可选值会被自动省略。客户端不发送时间戳，服务端使用自身的接收时间。

载荷中**没有任何字段**用于传递姓名、邮箱、Apple ID、账号、设备名称或序列号、硬件 UUID、Wi‑Fi 网络名称、蓝牙设备信息、AI API Key、AI 对话/日志或精确地理位置。应用不使用任何第三方分析 SDK。心跳采用尽力而为机制，超时时间为 `2.5` 秒，不阻塞启动与任何功能。客户端在启动、屏幕唤醒以及每 `6` 小时检查一次；两次成功发送至少间隔 `20` 小时（日常约每天 1 次），失败尝试进入 `6` 小时冷却。

## 服务端如何处理数据

- **应用域 HMAC-SHA256 假名化**：`install_id` 是随机安装标识而非硬件标识。服务端不存储明文 `install_id`，而是在内存中使用服务器密钥对 `app_id` 与 `install_id` 计算 `HMAC-SHA256` 假名哈希。同一应用的心跳可跨次关联，因此属于**假名化数据**，而非完全不可关联的匿名数据；同时按 `app_id` 隔离哈希可防止同一个 UUID 在不同应用间被关联。
- **状态存储与 365 天保留清理**：独立 SQLite 数据库维护最新安装状态表（`install_state`）、按天日活表（`daily_activity`）以及下载计数快照表（`download_snapshots`）。后台定时任务每 12 小时自动清理 `daily_activity` 中超过 `365` 天的历史行；`install_state`（含首次/最近观测时间 `first_seen_at`、`last_seen_at`）与 `download_snapshots` 不会被该任务清除。`first_app_version` 记录服务端为该假名首次接受心跳时的版本号（**首次观测版本**，并非一定等于用户最早安装的版本）。
- **统计查询访问隔离**：`/v1/ping` 上报端点面向公网客户端开放，统计聚合查询 `/v1/stats` 默认通过 `STATS_PUBLIC=false` 关闭公开访问（需管理员 Token 才能查看）；关闭公开看板不会影响客户端上报。
- **估测与活跃安装统计**：任何人都可能伪造公开心跳请求，因此 `observed_installs` 仅为观测估算；服务端同时统计在至少两个不同 UTC 日期均出现过的 `established_installs` 作为更保守的装机参考。
- **IP 处理原则**：网络链路与 Nginx 需读取源 IP 以传输和限制突发请求速率，服务端仅在内存中执行突发限流，绝不将来源 IP 写入数据库或载荷中。关闭遥测或卸载应用都会停止未来心跳，服务端无法区分这两种情况，超过统计窗口未再上报只代表进入非活跃状态。

## 语言上报与 SQL 聚合示例

`os_language` 记录规范化后的第一系统首选语言，`app_language` 记录应用实际显示的界面语言。保留两个字段可以区分“系统语言为英文或其他语种但界面显示为简体中文”与“系统与应用语言一致”的分布情况。

例如，查看按系统首选语言（或版本 / 图标位置）分布的只读统计查询：

```sql
SELECT os_language, COUNT(*) AS audience
FROM install_state
WHERE app_id = 'notchhub'
  AND os_language IS NOT NULL
GROUP BY os_language
ORDER BY audience DESC;
```

查看系统语言与应用展示语言不一致的装机分布：

```sql
SELECT os_language, app_language, COUNT(*) AS installs
FROM install_state
WHERE app_id = 'notchhub'
  AND os_language IS NOT NULL
  AND app_language IS NOT NULL
  AND os_language <> app_language
GROUP BY os_language, app_language
ORDER BY installs DESC;
```

## 软件版本检查与单包更新

- NotchHub 定期（或用户手动点击「检查更新」）访问 `https://notchhub.jclab.asia/v1/update/latest` 获取最新正式版本号、`SHA256` 校验码与更新说明；该请求**仅接收服务端返回的 JSON 元数据，不携带任何 `install_id` 或用户隐私信息**。
- 当用户手动确认升级时，客户端从 `/v1/update/download/latest` 下载最新安装包并强制比对 `SHA256`，校验通过后再原子替换应用包并保留本地 `config.json` 配置。服务端磁盘仅保存最新一版安装包。

## 源码参考

- 遥测客户端与新用户引导实现：[TelemetryService.swift](../Packages/NotchKit/Sources/CoreModel/TelemetryService.swift)、[TelemetryOnboardingView.swift](../App/Support/TelemetryOnboardingView.swift)
- 独立自托管服务端实现：[notchhub_server.py](../server/notchhub_server.py)
- 隐私与遥测设计规范参考：[lingyired/status-trio](https://github.com/lingyired/status-trio/blob/main/docs/privacy-telemetry.md)
