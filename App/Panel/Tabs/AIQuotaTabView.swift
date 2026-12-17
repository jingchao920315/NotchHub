import AIUsageKit
import Charts
import CoreModel
import SwiftUI
import SystemKit
import WidgetShared

// MARK: - 标签 3：AI 额度与消耗分析工作台

struct AIQuotaTabView: View {
    @Bindable var store: MetricsStore
    let palette: ResolvedPalette
    @State private var selectedProvider: AIProviderID = .antigravity

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                summaryPill("今日 Tokens", TokenFormat.compact(store.aiUsage.todayTokens))
                summaryPill("今日等值费用", TokenFormat.usd(store.aiUsage.todayCostUSD))
                summaryPill(
                    "本周 Tokens",
                    TokenFormat.compact(store.aiUsage.providers.values.reduce(0) { $0 + $1.weekTokens })
                )
            }

            providerSelectorStrip

            if let summary = store.aiUsage.providers[selectedProvider] {
                if !summary.installed {
                    BentoCard(palette: palette, padding: 14) {
                        Text("未检测到 \(selectedProvider.displayName) 本地会话日志")
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(palette.textPrimary)
                        Text("扫描路径：\(selectedProvider.defaultPathHint)")
                            .font(.system(size: 10.5, design: .monospaced))
                            .foregroundStyle(palette.textMuted)
                            .textSelection(.enabled)
                        Text("运行一次该工具并产生对话后，日志会自动落盘并被 NotchHub 实时统计。")
                            .font(.system(size: 11))
                            .foregroundStyle(palette.textSecondary)
                    }
                } else {
                    quotaDetailCard(summary)
                    hourlyChartCard(summary)
                    breakdownCard(summary)
                }
            } else {
                BentoCard(palette: palette, padding: 14) {
                    Text("\(selectedProvider.displayName) 已在设置中停用")
                        .font(.system(size: 12))
                        .foregroundStyle(palette.textSecondary)
                }
            }
        }
        .onAppear {
            if let firstInstalled = orderedDisplayProviders.first(where: { store.aiUsage.providers[$0]?.installed == true }) {
                selectedProvider = firstInstalled
            } else if let firstEnabled = orderedDisplayProviders.first {
                selectedProvider = firstEnabled
            }
        }
        .onChange(of: orderedDisplayProviders) { _, newList in
            if !newList.contains(selectedProvider), let fallback = newList.first {
                selectedProvider = fallback
            }
        }
    }

    private var orderedDisplayProviders: [AIProviderID] {
        let enabled = AIProviderID.allCases.filter { store.config.isProviderEnabled($0) }
        return enabled.sorted { lhs, rhs in
            let lInst = store.aiUsage.providers[lhs]?.installed == true
            let rInst = store.aiUsage.providers[rhs]?.installed == true
            if lInst != rInst { return lInst }
            let lTok = store.aiUsage.providers[lhs]?.todayTokens ?? 0
            let rTok = store.aiUsage.providers[rhs]?.todayTokens ?? 0
            if lTok != rTok { return lTok > rTok }
            return false
        }
    }

    private var providerSelectorStrip: some View {
        HorizontalWheelScrollView {
            HStack(spacing: 6) {
                ForEach(orderedDisplayProviders) { provider in
                    let isSelected = selectedProvider == provider
                    let isInstalled = store.aiUsage.providers[provider]?.installed == true
                    Button {
                        withAnimation(.easeOut(duration: 0.14)) {
                            selectedProvider = provider
                        }
                    } label: {
                        HStack(spacing: 5) {
                            Image(systemName: provider.symbol)
                                .font(.system(size: 10.5, weight: .semibold))
                            Text(provider.compactName)
                                .font(.system(size: 11, weight: isSelected ? .semibold : .medium))
                            if isInstalled {
                                Circle()
                                    .fill(palette.success)
                                    .frame(width: 5, height: 5)
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5.5)
                        .foregroundStyle(isSelected ? palette.textPrimary : palette.textSecondary)
                        .background(
                            Capsule()
                                .fill(isSelected ? palette.accent.opacity(0.20) : palette.controlFill)
                        )
                        .overlay(
                            Capsule()
                                .strokeBorder(isSelected ? palette.accent.opacity(0.55) : palette.cardBorder, lineWidth: isSelected ? 1.0 : 0.6)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 1)
        }
        .frame(height: 30)
    }

    private func summaryPill(_ title: String, _ value: String) -> some View {
        BentoCard(palette: palette, padding: 9) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(palette.textSecondary)
            Text(value)
                .font(.system(size: 14.5, weight: .bold, design: .rounded))
                .foregroundStyle(palette.textPrimary)
                .monospacedDigit()
        }
    }

    private func quotaDetailCard(_ s: ProviderUsageSummary) -> some View {
        BentoCard(palette: palette, padding: 12) {
            HStack {
                Label("周期额度", systemImage: s.provider.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if let plan = s.planLabel {
                    StatusBadge(text: plan.uppercased(), tint: palette.accent)
                }
            }

            HStack(spacing: 10) {
                if let fh = s.fiveHour {
                    quotaWindowCard(label: "5h", title: "5 小时窗口", window: fh)
                }
                if let wk = s.weekly {
                    quotaWindowCard(label: "周", title: "周额度窗口", window: wk)
                }
            }

            HStack {
                Text("近 30m 速率：\(TokenFormat.compact(Int(s.burnRateTokensPerMin)))/m")
                Spacer()
                if let exh = s.estimatedExhaustion {
                    Text("预计 \(TimeFormat.compact(exh)) 后耗尽")
                        .foregroundStyle(palette.warning)
                } else {
                    Text("今日 \(TokenFormat.compact(s.todayTokens)) · \(TokenFormat.usd(s.todayCostUSD))")
                }
            }
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(palette.textSecondary)
            .monospacedDigit()
        }
    }

    private func quotaWindowCard(label: String, title: String, window: QuotaWindow) -> some View {
        let pillBlue = Color(red: 0.24, green: 0.52, blue: 0.96)
        return VStack(alignment: .leading, spacing: 5) {
            QuotaWindowBadge(
                label: label,
                percent: window.usedPercent,
                barColor: pillBlue,
                height: 30
            )
            HStack(spacing: 4) {
                Text(window.source == .official ? "官方" : "估算")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(window.source == .official ? palette.info : palette.textMuted)
                Spacer()
                if let r = window.resetsAt, r.timeIntervalSinceNow > 0 {
                    Text("\(TimeFormat.compact(r.timeIntervalSinceNow))后重置")
                        .font(.system(size: 9.5))
                        .foregroundStyle(palette.textSecondary)
                        .monospacedDigit()
                }
            }
            .padding(.horizontal, 2)
        }
        .frame(maxWidth: .infinity)
    }

    private func hourlyChartCard(_ s: ProviderUsageSummary) -> some View {
        BentoCard(palette: palette, padding: 12) {
            SectionHeaderLabel(
                title: "过去 24 小时 Token 消耗",
                symbol: "chart.bar.fill",
                trailing: "近 30 天 \(TokenFormat.compact(s.monthTokens))",
                palette: palette
            )

            Chart(s.hourly24) { bucket in
                BarMark(
                    x: .value("时间", bucket.hourStart, unit: .hour),
                    y: .value("Tokens", bucket.tokens)
                )
                .foregroundStyle(palette.accent.gradient)
                .cornerRadius(2.5)
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .hour, count: 6)) { _ in
                    AxisValueLabel(format: .dateTime.hour())
                        .font(.system(size: 9))
                }
            }
            .chartYAxis(.hidden)
            .frame(height: 76)
        }
    }

    private func breakdownCard(_ s: ProviderUsageSummary) -> some View {
        VStack(spacing: 8) {
            if !s.byModel.isEmpty {
                BentoCard(palette: palette, padding: 12) {
                    SectionHeaderLabel(title: "近 7 天模型分布", symbol: "cpu", palette: palette)
                    ForEach(s.byModel) { m in
                        HStack {
                            Text(m.model)
                                .font(.system(size: 11))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(TokenFormat.compact(m.tokens)) · \(TokenFormat.usd(m.costUSD))")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(palette.textSecondary)
                                .monospacedDigit()
                        }
                    }
                }
            }

            if !s.byProject.isEmpty {
                BentoCard(palette: palette, padding: 12) {
                    SectionHeaderLabel(title: "近 7 天会话/项目排行", symbol: "folder", palette: palette)
                    ForEach(s.byProject) { p in
                        HStack {
                            Text(p.project)
                                .font(.system(size: 11))
                                .foregroundStyle(palette.textPrimary)
                                .lineLimit(1)
                            Spacer()
                            Text("\(TokenFormat.compact(p.tokens)) · \(TokenFormat.usd(p.costUSD))")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(palette.textSecondary)
                                .monospacedDigit()
                        }
                    }
                }
            }
        }
    }
}
