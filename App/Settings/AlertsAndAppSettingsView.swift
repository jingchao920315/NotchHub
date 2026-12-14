import CoreModel
import SwiftUI

// MARK: - 监控、告警与通用设置（macOS 原生 Grouped Form）

struct AlertsAndAppSettingsView: View {
    @Bindable var store: MetricsStore
    let onLaunchAtLoginChange: (Bool) -> Void
    let onHotKeyChange: (Bool) -> Void
    let onEvaluateNotch: () -> Void

    var body: some View {
        Form {
            Section("采集频率") {
                Picker("面板关闭时（省电模式）", selection: $store.config.sampleIntervalIdle) {
                    Text("1 秒").tag(1.0)
                    Text("2 秒").tag(2.0)
                    Text("5 秒").tag(5.0)
                }

                Picker("面板打开时（实时刷新）", selection: $store.config.sampleIntervalActive) {
                    Text("0.5 秒").tag(0.5)
                    Text("1 秒").tag(1.0)
                    Text("2 秒").tag(2.0)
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

            Section("关于") {
                LabeledContent("NotchHub") {
                    Text("v0.1.0 · Apple Silicon 原生菜单栏与 AI 额度工作台")
                        .foregroundStyle(.secondary)
                }

                HStack {
                    Spacer()
                    Button("恢复全部默认设置", role: .destructive) {
                        store.config = AppConfig()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
