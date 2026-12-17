import AIUsageKit
import CoreModel
import SwiftUI

// MARK: - AI 额度设置（国际 + 国内主流大模型 Coding Agent 监控）

struct AIUsageSettingsView: View {
    @Bindable var store: MetricsStore

    var body: some View {
        Form {
            Section {
                providerToggleRow(.antigravity, isOn: $store.config.aiAntigravityEnabled)
                providerToggleRow(.claudeCode, isOn: $store.config.aiClaudeEnabled)
                providerToggleRow(.codex, isOn: $store.config.aiCodexEnabled)
                providerToggleRow(.openClaw, isOn: $store.config.aiOpenClawEnabled)
                providerToggleRow(.qwenCode, isOn: $store.config.aiQwenCodeEnabled)
                providerToggleRow(.kimiCode, isOn: $store.config.aiKimiCodeEnabled)
                providerToggleRow(.trae, isOn: $store.config.aiTraeEnabled)
                providerToggleRow(.codeBuddy, isOn: $store.config.aiCodeBuddyEnabled)
                providerToggleRow(.qoder, isOn: $store.config.aiQoderEnabled)
                providerToggleRow(.openCode, isOn: $store.config.aiOpenCodeEnabled)
            } header: {
                Text("AI 模型与 Agent")
            } footer: {
                Text("仅在本地读取会话日志，可按需开启需要监控的工具。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("其他 Agent 套餐估算") {
                Picker("默认额度档位", selection: $store.config.aiDomesticPlan) {
                    ForEach(DomesticAgentPlan.allCases) { plan in
                        Text(plan.displayName).tag(plan)
                    }
                }

                if store.config.aiDomesticPlan == .custom {
                    TextField("自定义 5h 加权 token 上限", value: $store.config.aiDomesticCustom5hLimit, format: .number)
                }
            }

            Section("Antigravity 套餐估算") {
                Picker("订阅套餐", selection: $store.config.aiAntigravityPlan) {
                    ForEach(AntigravityPlan.allCases) { plan in
                        Text(plan.displayName).tag(plan)
                    }
                }

                if store.config.aiAntigravityPlan == .custom {
                    TextField("自定义 5h 加权 token 上限", value: $store.config.aiAntigravityCustom5hLimit, format: .number)
                }
            }

            Section("Claude Code 额度计算") {
                Picker("订阅套餐（本地估算上限）", selection: $store.config.aiClaudePlan) {
                    ForEach(ClaudePlan.allCases) { plan in
                        Text(plan.displayName).tag(plan)
                    }
                }

                if store.config.aiClaudePlan == .custom {
                    TextField("自定义 5h 加权 token 上限", value: $store.config.aiClaudeCustom5hLimit, format: .number)
                }

                Toggle(isOn: $store.config.aiClaudeUseOfficialOAuth) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("启用官方 OAuth 额度接口（实验性）")
                        Text("读取钥匙串「Claude Code-credentials」调用非公开接口，失败时自动回退本地估算。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("采样与解析诊断") {
                Picker("日志刷新间隔", selection: $store.config.aiRefreshInterval) {
                    Text("15 秒").tag(15.0)
                    Text("20 秒").tag(20.0)
                    Text("30 秒").tag(30.0)
                    Text("60 秒").tag(60.0)
                    Text("120 秒").tag(120.0)
                    Text("5 分钟").tag(300.0)
                }

                let policy = store.currentSamplingPolicy
                if policy.isAutoThrottled && policy.aiInterval > store.config.aiRefreshInterval + 0.5 {
                    Text("节能保护生效中，当前实际 AI 刷新间隔已自动调整为 \(Int(policy.aiInterval)) 秒。")
                        .font(.caption)
                        .foregroundStyle(Color.green)
                }

                let summaries = store.aiUsage.orderedProviders.filter {
                    store.config.isProviderEnabled($0.provider)
                }
                LabeledContent("数据状态") {
                    VStack(alignment: .trailing, spacing: 3) {
                        if summaries.isEmpty {
                            Text("暂未检测到本地会话日志")
                        } else {
                            ForEach(summaries) { item in
                                Text("\(item.provider.compactName)：\(item.installed ? "已连接" : "无日志") · 今日 \(TokenFormat.compact(item.todayTokens)) · 异常 \(item.parseErrors)")
                            }
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                HStack {
                    Spacer()
                    Button("立即刷新全部用量") {
                        store.refreshAIUsageNow()
                    }
                }
            }
        }
        .formStyle(.grouped)
    }

    private func providerToggleRow(_ id: AIProviderID, isOn: Binding<Bool>) -> some View {
        let enabled = isOn.wrappedValue
        let installed = store.aiUsage.providers[id]?.installed == true
        let activeHighlight = enabled && installed
        let statusText = !enabled ? "未启用" : (installed ? "已连接" : "无日志")
        return Toggle(isOn: isOn) {
            HStack(spacing: 10) {
                Image(systemName: id.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(activeHighlight ? Color.accentColor : Color.secondary)
                    .frame(width: 24, height: 24)
                    .background(
                        (activeHighlight ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06)),
                        in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(id.displayName)
                        Text(statusText)
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(activeHighlight ? Color.green : Color.secondary)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(
                                (activeHighlight ? Color.green.opacity(0.14) : Color.primary.opacity(0.06)),
                                in: Capsule()
                            )
                    }
                    Text(id.defaultPathHint)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}
