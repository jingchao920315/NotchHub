import AIUsageKit
import CoreModel
import SwiftUI

// MARK: - AI 额度设置（macOS 原生 Grouped Form）

struct AIUsageSettingsView: View {
    @Bindable var store: MetricsStore

    var body: some View {
        Form {
            Section("AI 编程工具监控") {
                Toggle(isOn: $store.config.aiAntigravityEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Antigravity")
                        Text("扫描 ~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle(isOn: $store.config.aiClaudeEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Claude Code")
                        Text("扫描 ~/.claude/projects/**/*.jsonl 计算 5h 会话块与等值费用")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Toggle(isOn: $store.config.aiCodexEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Codex CLI")
                        Text("读取 ~/.codex/sessions/**/*.jsonl 中的官方 5h / 周额度与增量 token")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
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

                LabeledContent("数据状态") {
                    VStack(alignment: .trailing, spacing: 3) {
                        if let a = store.aiUsage.antigravitySummary {
                            Text("Antigravity：\(a.installed ? "已连接" : "无日志") · 今日 \(TokenFormat.compact(a.todayTokens)) · 异常 \(a.parseErrors)")
                        }
                        if let c = store.aiUsage.claudeSummary {
                            Text("Claude：\(c.installed ? "已连接" : "无日志") · 今日 \(TokenFormat.compact(c.todayTokens)) · 异常 \(c.parseErrors)")
                        }
                        if let x = store.aiUsage.codexSummary {
                            Text("Codex：\(x.installed ? "已连接" : "无日志") · 今日 \(TokenFormat.compact(x.todayTokens)) · 异常 \(x.parseErrors)")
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
}
