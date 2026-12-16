import CoreModel
import SwiftUI
import SystemKit

// MARK: - 监控、告警与通用设置（macOS 原生 Grouped Form）

struct AlertsAndAppSettingsView: View {
    @Bindable var store: MetricsStore
    @Bindable var updateManager: UpdateManager
    @Bindable var telemetryService: TelemetryService
    let onLaunchAtLoginChange: (Bool) -> Void
    let onHotKeyChange: (Bool) -> Void
    let onEvaluateNotch: () -> Void
    var onOpenOnboarding: () -> Void = {}

    @State private var autoClampedTip: String?
    @State private var showTelemetryDetails = false

    private let activeOptions: [TimeInterval] = [0.5, 1.0, 1.5, 2.0, 3.0]
    private let idleOptions: [TimeInterval] = [1.0, 2.0, 4.0, 6.0, 10.0]

    var body: some View {
        let policy = store.currentSamplingPolicy
        Form {
            Section("采样频率与节能防呆") {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: 10),
                        GridItem(.flexible(), spacing: 10),
                    ],
                    spacing: 10
                ) {
                    ForEach(SamplingProfile.presetCases) { profile in
                        samplingProfileCard(profile)
                    }
                }
                .padding(.vertical, 4)

                // 当前真实运行节拍状态条
                HStack(spacing: 8) {
                    Label {
                        Text(
                            "当前生效：前台 \(SamplingProfile.formatSeconds(policy.activeInterval)) · 后台 \(SamplingProfile.formatSeconds(policy.idleInterval)) · 蓝牙 \(SamplingProfile.formatSeconds(policy.bluetoothInterval)) · AI \(SamplingProfile.formatSeconds(policy.aiInterval))"
                        )
                        .font(.system(size: 11.5, design: .monospaced))
                        .foregroundStyle(Color.secondary)
                    } icon: {
                        Image(systemName: policy.isAutoThrottled ? "leaf.fill" : "clock.arrow.circlepath")
                            .foregroundStyle(policy.isAutoThrottled ? Color.green : Color.secondary)
                    }

                    Spacer(minLength: 4)

                    if let reason = policy.throttleReason {
                        Text(reason)
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Color.green)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.green.opacity(0.12), in: Capsule())
                    }
                }

                Toggle(isOn: $store.config.autoPowerSaveOnBattery) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("电池供电 / 低电量模式自动降频省电")
                        Text("拔掉电源时自动下调一档采样并跳过后台进程扫描；开启系统低电量模式时自动切入省电采样，接通电源后自动恢复。")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }

                Toggle(isOn: Binding(
                    get: { store.config.samplingProfile == .custom },
                    set: { enabled in
                        autoClampedTip = nil
                        if enabled {
                            store.config.samplingProfile = .custom
                            store.config.normalizeSamplingIntervals()
                        } else {
                            store.config.applySamplingProfile(.balanced)
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("使用自定义采样频率（高级）")
                        Text("开启后可手动微调前后台间隔；系统会自动防呆约束后台不快于前台。")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }

                if store.config.samplingProfile == .custom {
                    Picker("面板打开时（前台）", selection: Binding(
                        get: { store.config.sampleIntervalActive },
                        set: { newValue in
                            let oldIdle = store.config.sampleIntervalIdle
                            store.config.sampleIntervalActive = newValue
                            store.config.normalizeSamplingIntervals()
                            if store.config.sampleIntervalIdle > oldIdle {
                                autoClampedTip = "已自动修正：后台采样间隔已同步上调至 \(SamplingProfile.formatSeconds(store.config.sampleIntervalIdle))（不会快于前台）"
                            } else {
                                autoClampedTip = nil
                            }
                        }
                    )) {
                        ForEach(mergedOptions(activeOptions, current: store.config.sampleIntervalActive), id: \.self) { sec in
                            Text(formatOptionTitle(sec)).tag(sec)
                        }
                    }

                    let validIdleOptions = mergedOptions(
                        idleOptions.filter { $0 >= store.config.sampleIntervalActive },
                        current: store.config.sampleIntervalIdle
                    )
                    Picker("面板关闭时（后台）", selection: Binding(
                        get: { store.config.sampleIntervalIdle },
                        set: { newValue in
                            store.config.sampleIntervalIdle = max(newValue, store.config.sampleIntervalActive)
                            store.config.normalizeSamplingIntervals()
                            autoClampedTip = nil
                        }
                    )) {
                        ForEach(validIdleOptions, id: \.self) { sec in
                            Text(formatOptionTitle(sec)).tag(sec)
                        }
                    }

                    if let tip = autoClampedTip {
                        Label(tip, systemImage: "checkmark.shield.fill")
                            .font(.caption)
                            .foregroundStyle(Color.accentColor)
                    }
                }

                if store.config.samplingProfile == .accurate || policy.idleInterval <= 1.0 {
                    Label(
                        "当前后台采样频率较高，会增加 CPU 唤醒次数；日常使用建议选择「均衡模式」或「性能优先」。",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(Color.orange)
                }
            }

            Section("系统与额度告警通知（E2）") {
                Toggle("启用桌面告警通知", isOn: $store.config.alerts.enabled)

                Stepper("CPU 高温阈值：\(Int(store.config.alerts.cpuTempMax))°C", value: $store.config.alerts.cpuTempMax, in: 65...105, step: 5)

                Toggle("内存压力达到严重级别时提醒", isOn: $store.config.alerts.memoryPressureAlert)

                Stepper("磁盘剩余空间低于：\(Int(store.config.alerts.diskFreeMinGB)) GB", value: $store.config.alerts.diskFreeMinGB, in: 5...100, step: 5)

                Stepper("AI 5 小时额度提醒阈值：\(Int(store.config.alerts.aiQuotaWarnPercent))%", value: $store.config.alerts.aiQuotaWarnPercent, in: 50...95, step: 5)

                Toggle("AI 5 小时额度重置时通知", isOn: $store.config.alerts.aiQuotaResetNotify)
            }

            Section("通用与快捷键") {
                Toggle("登录时自动启动 NotchHub", isOn: Binding(
                    get: { store.config.launchAtLogin },
                    set: { store.config.launchAtLogin = $0; onLaunchAtLoginChange($0) }
                ))

                Toggle("启用全局快捷键呼出面板（⌥⌘S）", isOn: Binding(
                    get: { store.config.globalHotKeyEnabled },
                    set: { store.config.globalHotKeyEnabled = $0; onHotKeyChange($0) }
                ))

                Toggle(isOn: Binding(
                    get: { store.config.notchGuardEnabled },
                    set: { store.config.notchGuardEnabled = $0; onEvaluateNotch() }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("刘海防遮挡感知（E1）")
                        Text("当刘海右侧菜单栏空间紧张时在工作台顶部提示。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("软件更新") {
                LabeledContent("当前版本") {
                    Text("v\(updateManager.currentVersion) (Build \(updateManager.currentBuild))")
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(Color.secondary)
                }

                Toggle("自动检查新版本", isOn: $store.config.autoCheckUpdates)

                if let checkedAt = store.config.updateLastCheckedAt {
                    LabeledContent("上次检查时间") {
                        Text(checkedAt.formatted(date: .abbreviated, time: .shortened))
                            .foregroundStyle(Color.secondary)
                    }
                }

                updateStatusView

                HStack {
                    Button(updateManager.isBusy ? "正在处理…" : "检查更新") {
                        updateManager.checkForUpdatesNow(manual: true)
                    }
                    .disabled(updateManager.isBusy)

                    Spacer()

                    if case .available = updateManager.state {
                        Button("忽略此版本") {
                            updateManager.skipAvailableVersion()
                        }
                        Button("立即下载并升级") {
                            updateManager.downloadAndInstallLatest()
                        }
                        .buttonStyle(.borderedProminent)
                    } else if case .failed = updateManager.state, updateManager.availableRelease != nil {
                        Button("重试下载升级") {
                            updateManager.downloadAndInstallLatest()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
            }

            Section("隐私与匿名统计") {
                Toggle(isOn: Binding(
                    get: { store.config.telemetryConsent == .enabled },
                    set: { enabled in
                        store.config.telemetryConsent = enabled ? .enabled : .disabled
                        if enabled {
                            telemetryService.triggerCheckIfNeeded(store: store)
                        }
                    }
                )) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("发送匿名活跃统计（默认开启，可随时关闭）")
                        Text("仅在正式构建中每 20 小时至多发送 1 次随机 UUID 心跳；绝不上传账号、设备名称、Wi‑Fi、AI 额度或点击记录。")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }

                LabeledContent("运行环境") {
                    Text(TelemetryService.isEligibleProductionBuild ? "正式发布构建（允许上报）" : "开发/调试构建（已自动屏蔽）")
                        .font(.caption)
                        .foregroundStyle(TelemetryService.isEligibleProductionBuild ? Color.green : Color.secondary)
                }

                if let lastSent = store.config.telemetryLastSentAt {
                    LabeledContent("最近成功上报") {
                        Text(lastSent.formatted(date: .abbreviated, time: .shortened))
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                    }
                }

                DisclosureGroup("查看上报字段与隐私说明", isExpanded: $showTelemetryDetails) {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("• 必选字段：schema_version (1)、app_id (notchhub)、随机 install_id、app_version")
                        Text("• 可选字段：app_build、os_name (macOS)、os_version、arch (arm64)、distribution (direct)、os_language、app_language、icon_location")
                        Text("• 服务端机制：使用 HMAC-SHA256 对 install_id 假名化；不保存来源 IP；daily_activity 超过 365 天自动清理；统计接口默认关闭公开访问。")
                    }
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
                    .padding(.vertical, 4)
                }

                HStack {
                    Link(
                        "完整隐私与遥测文档 ↗",
                        destination: URL(string: "https://github.com/jingchao920315/NotchHub/blob/main/docs/privacy-telemetry.md")!
                    )
                    .font(.caption)

                    Spacer()

                    Button("重新查看新手引导…") {
                        onOpenOnboarding()
                    }
                }
            }

            Section("关于") {
                LabeledContent("NotchHub") {
                    Text("v\(updateManager.currentVersion) · Apple Silicon 原生菜单栏与 AI 额度工作台")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Spacer()
                    Button("恢复全部默认设置", role: .destructive) {
                        autoClampedTip = nil
                        store.config = AppConfig()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    @ViewBuilder
    private var updateStatusView: some View {
        switch updateManager.state {
        case .idle:
            EmptyView()
        case .checking:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("正在从服务端查询最新版本…")
                    .font(.caption)
                    .foregroundStyle(Color.secondary)
            }
        case .upToDate(let current):
            Label("当前已是最新版本（v\(current)）", systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(Color.green)
        case .available(let manifest):
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Label("发现新版本 v\(manifest.version) (Build \(manifest.build))", systemImage: "arrow.down.circle.fill")
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                    Spacer()
                    Text(ByteFormat.size(Double(max(0, manifest.size_bytes)), spaced: true))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Color.secondary)
                }
                if !manifest.release_notes.isEmpty {
                    Text(manifest.release_notes)
                        .font(.caption)
                        .foregroundStyle(Color.primary)
                }
                Text("SHA256: \(manifest.sha256.prefix(16))…")
                    .font(.system(size: 10.5, design: .monospaced))
                    .foregroundStyle(Color.secondary)
            }
            .padding(.vertical, 4)
        case .downloading(_, let progress, let received, let total, let speed):
            let pct = Int((progress * 100).rounded())
            let speedStr = speed > 0 ? " · \(ByteFormat.rateString(speed))" : ""
            VStack(alignment: .leading, spacing: 6) {
                UpdateProgressCapsuleView(
                    text: "正在下载... \(pct)%\(speedStr)",
                    progress: progress,
                    tint: Color.accentColor,
                    compact: false
                )
                Text("已下载 \(ByteFormat.size(Double(max(0, received)), spaced: true)) / \(ByteFormat.size(Double(max(1, total)), spaced: true))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Color.secondary)
            }
        case .verifying:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("正在校验安装包 SHA256…")
                    .font(.caption)
            }
        case .installing:
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text("正在安装更新并准备重启…")
                    .font(.caption)
            }
        case .completedPrompt(let message):
            Label(message, systemImage: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(Color.green)
        case .failed(let message):
            Label(message, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(Color.red)
        }
    }

    private func samplingProfileCard(_ profile: SamplingProfile) -> some View {
        let isSelected = store.config.samplingProfile == profile
        let badgeTint = profileBadgeTint(profile)
        return Button {
            autoClampedTip = nil
            store.config.applySamplingProfile(profile)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    Image(systemName: profile.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)

                    Text(profile.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.primary)

                    Spacer(minLength: 4)

                    Text(profile.badge)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(badgeTint)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(badgeTint.opacity(0.14), in: Capsule())
                }

                Text(profile.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Color.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)

                Text(
                    "前台 \(SamplingProfile.formatSeconds(profile.activeInterval)) · 后台 \(SamplingProfile.formatSeconds(profile.idleInterval)) · AI \(SamplingProfile.formatSeconds(profile.aiInterval))"
                )
                .font(.system(size: 10.5, design: .monospaced))
                .foregroundStyle(isSelected ? Color.primary.opacity(0.85) : Color.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(isSelected ? Color.accentColor.opacity(0.10) : Color.primary.opacity(0.035))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .stroke(
                        isSelected ? Color.accentColor : Color.primary.opacity(0.09),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func profileBadgeTint(_ profile: SamplingProfile) -> Color {
        switch profile {
        case .accurate: Color.orange
        case .balanced: Color.accentColor
        case .performance: Color.cyan
        case .powerSaver: Color.green
        case .custom: Color.secondary
        }
    }

    private func mergedOptions(_ base: [TimeInterval], current: TimeInterval) -> [TimeInterval] {
        var result = base
        if !result.contains(where: { abs($0 - current) < 0.01 }) {
            result.append(current)
            result.sort()
        }
        return result
    }

    private func formatOptionTitle(_ seconds: TimeInterval) -> String {
        if seconds.rounded() == seconds {
            return "\(Int(seconds)) 秒"
        }
        return String(format: "%.1f 秒", seconds)
    }
}
