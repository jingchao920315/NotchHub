import CoreModel
import SwiftUI
import SystemKit

// MARK: - 快捷操作与电源设置（macOS 原生 Grouped Form）

struct QuickActionsSettingsView: View {
    @Bindable var store: MetricsStore

    var body: some View {
        Form {
            Section("快捷控制面板") {
                Toggle("在概览页显示快捷控制卡片", isOn: $store.config.quickActionsEnabled)
            }

            Section {
                ForEach(orderedAllActions, id: \.self) { action in
                    let enabled = store.config.quickActions.contains(action)
                    HStack(spacing: 10) {
                        Toggle(isOn: Binding(
                            get: { enabled },
                            set: { on in
                                if on {
                                    if !store.config.quickActions.contains(action) {
                                        store.config.quickActions.append(action)
                                    }
                                } else {
                                    store.config.quickActions.removeAll { $0 == action }
                                }
                            }
                        )) {
                            Label(action.title, systemImage: action.symbol)
                        }
                        .toggleStyle(.checkbox)

                        Spacer()

                        if enabled, let idx = store.config.quickActions.firstIndex(of: action) {
                            Button {
                                if idx > 0 { store.config.quickActions.swapAt(idx, idx - 1) }
                            } label: {
                                Image(systemName: "chevron.up").font(.system(size: 10))
                            }
                            .buttonStyle(.borderless)
                            .disabled(idx == 0)

                            Button {
                                if idx + 1 < store.config.quickActions.count {
                                    store.config.quickActions.swapAt(idx, idx + 1)
                                }
                            } label: {
                                Image(systemName: "chevron.down").font(.system(size: 10))
                            }
                            .buttonStyle(.borderless)
                            .disabled(idx + 1 >= store.config.quickActions.count)
                        }
                    }
                }
            } header: {
                Text("可用操作与顺序")
            }

            Section("合盖不睡选项") {
                Toggle(isOn: $store.config.lidNoSleepAllowOnBattery) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("允许仅用电池时开启")
                        Text("不插电时也允许保持系统唤醒，请注意散热与电量。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle(isOn: $store.config.lidNoSleepTurnOffDisplay) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("合盖时关闭内建显示器")
                        Text("未连接外接显示器时让内置屏幕进入休眠。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private var orderedAllActions: [QuickActionID] {
        let enabled = store.config.quickActions
        let rest = QuickActionID.allCases.filter { !enabled.contains($0) }
        return enabled + rest
    }
}
