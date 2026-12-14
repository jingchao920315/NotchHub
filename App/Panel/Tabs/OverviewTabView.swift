import AIUsageKit
import CoreModel
import SwiftUI
import SystemKit

// MARK: - 标签 1：Bento 概览仪表盘（低饱和 Linear 配色）

struct OverviewTabView: View {
    @Bindable var store: MetricsStore
    let palette: ResolvedPalette
    let onNavigate: (PanelTab) -> Void
    @State private var showAwakeTimerBar = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Button { onNavigate(.performance) } label: {
                    computeBentoCard
                }
                .buttonStyle(.plain)

                Button { onNavigate(.performance) } label: {
                    memoryStorageBentoCard
                }
                .buttonStyle(.plain)
            }

            if store.config.aiAntigravityEnabled || store.config.aiClaudeEnabled || store.config.aiCodexEnabled {
                Button { onNavigate(.ai) } label: {
                    aiOverviewCard
                }
                .buttonStyle(.plain)
            }

            if store.config.quickActionsEnabled && !store.config.quickActions.isEmpty {
                quickControlGrid
            }
        }
    }

    private var computeBentoCard: some View {
        BentoCard(palette: palette, padding: 11, isInteractive: true) {
            HStack {
                Image(systemName: "cpu")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                if let temp = store.sensors.cpuTemp {
                    StatusBadge(text: "\(Int(temp.rounded()))°C", tint: temp >= 85 ? palette.danger : palette.success)
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(Int((store.cpu.total * 100).rounded()))%")
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
                Text("CPU")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                Text("GPU \(Int((store.gpu.device * 100).rounded()))%")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.metricGPU)
                    .monospacedDigit()
            }

            LiveSparkline(values: store.cpuHistory, tint: palette.metricCPU)
                .frame(height: 36)

            HStack {
                Text("P:\(Int((store.cpu.pUsage * 100).rounded()))% · E:\(Int((store.cpu.eUsage * 100).rounded()))%")
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 9))
            }
            .font(.system(size: 10))
            .foregroundStyle(palette.textMuted)
            .monospacedDigit()
        }
    }

    private var memoryStorageBentoCard: some View {
        BentoCard(palette: palette, padding: 11, isInteractive: true) {
            HStack {
                Label("内存与存储", systemImage: "memorychip")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
                Spacer()
                StatusBadge(
                    text: store.memory.pressure == .normal ? "正常" : (store.memory.pressure == .warning ? "偏高" : "严重"),
                    tint: store.memory.pressure == .normal ? palette.success : (store.memory.pressure == .warning ? palette.warning : palette.danger)
                )
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("RAM")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text("\(ByteFormat.size(store.memory.used)) / \(ByteFormat.size(store.memory.total))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .monospacedDigit()
                }
                LinearProgressBar(progress: store.memory.usage, tint: palette.metricRAM, height: 5)
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("SSD 可用")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(palette.textSecondary)
                    Spacer()
                    Text(ByteFormat.size(store.disk.available))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .monospacedDigit()
                }
                LinearProgressBar(progress: store.disk.usage, tint: palette.metricSSD, height: 5)
            }

            HStack(spacing: 8) {
                Label(ByteFormat.rateString(store.network.downPerSec), systemImage: "arrow.down")
                Spacer()
                Label(ByteFormat.rateString(store.network.upPerSec), systemImage: "arrow.up")
            }
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(palette.textSecondary)
            .monospacedDigit()
            .padding(.top, 2)
        }
    }

    private var aiOverviewCard: some View {
        BentoCard(palette: palette, padding: 11, isInteractive: true) {
            HStack {
                Label("AI 编程额度", systemImage: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("今日 \(TokenFormat.compact(store.aiUsage.todayTokens)) · \(TokenFormat.usd(store.aiUsage.todayCostUSD))")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
                Image(systemName: "chevron.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(palette.textMuted)
            }

            VStack(spacing: 7) {
                if store.config.aiAntigravityEnabled, let agy = store.aiUsage.antigravitySummary {
                    aiCompactRow(summary: agy)
                }
                if store.config.aiClaudeEnabled, let claude = store.aiUsage.claudeSummary {
                    aiCompactRow(summary: claude)
                }
                if store.config.aiCodexEnabled, let codex = store.aiUsage.codexSummary {
                    aiCompactRow(summary: codex)
                }
            }
        }
    }

    private func aiCompactRow(summary: ProviderUsageSummary) -> some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: summary.provider.symbol)
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textSecondary)
                Text(summary.provider.displayName)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
            }
            .frame(width: 94, alignment: .leading)

            quotaPill(title: "5h", percent: summary.fiveHour?.usedPercent ?? 0)
            quotaPill(title: "周", percent: summary.weekly?.usedPercent ?? 0)

            Text(summary.fiveHour?.source == .official ? "官" : "估")
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(palette.textMuted)
                .frame(width: 14)
        }
    }

    private func quotaPill(title: String, percent: Double) -> some View {
        HStack(spacing: 4) {
            Text(title)
                .font(.system(size: 9.5))
                .foregroundStyle(palette.textSecondary)
            LinearProgressBar(progress: percent / 100.0, tint: palette.quotaColor(for: percent), height: 4.5)
            Text("\(Int(percent.rounded()))%")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .monospacedDigit()
                .frame(width: 28, alignment: .trailing)
        }
    }

    // MARK: - 2 列克制微光快捷控制胶囊（未开启纯中性银灰；已开启半透明微光底+细描边）

    private var quickControlGrid: some View {
        BentoCard(palette: palette, padding: 11) {
            HStack {
                Label("快捷控制", systemImage: "switch.2")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Button {
                    withAnimation(.easeOut(duration: 0.15)) {
                        showAwakeTimerBar.toggle()
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 9.5))
                        Text(showAwakeTimerBar ? "收起" : "常亮定时")
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(palette.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(palette.controlFill, in: Capsule())
                    .overlay(Capsule().strokeBorder(palette.cardBorder, lineWidth: 0.6))
                }
                .buttonStyle(.plain)
            }

            if showAwakeTimerBar {
                HStack(spacing: 6) {
                    Text("屏幕常亮：")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textSecondary)
                    ForEach([
                        ("30m", TimeInterval(30 * 60)),
                        ("1h", TimeInterval(60 * 60)),
                        ("2h", TimeInterval(2 * 3600)),
                    ], id: \.0) { label, sec in
                        Button(label) {
                            store.toggleAction(.keepDisplayAwake, duration: sec)
                            showAwakeTimerBar = false
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.mini)
                    }
                    Button("一直") {
                        store.toggleAction(.keepDisplayAwake, duration: nil)
                        showAwakeTimerBar = false
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                    Spacer()
                }
                .padding(.vertical, 2)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 7) {
                ForEach(store.config.quickActions) { action in
                    quickCapsuleTile(action)
                }
            }
        }
    }

    private func quickCapsuleTile(_ action: QuickActionID) -> some View {
        let active = store.isActionActive(action)
        return Button {
            store.toggleAction(action)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: action.symbol)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(active ? palette.accent : palette.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(
                        active ? palette.accent.opacity(0.18) : palette.controlFill,
                        in: Circle()
                    )

                VStack(alignment: .leading, spacing: 1) {
                    Text(action.title)
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(palette.textPrimary)
                        .lineLimit(1)
                    Text(quickStateLabel(action, active: active))
                        .font(.system(size: 9.5))
                        .foregroundStyle(active ? palette.accent : palette.textSecondary)
                        .monospacedDigit()
                }

                Spacer(minLength: 0)

                if active {
                    Circle()
                        .fill(palette.accent)
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: palette.accent.opacity(0.6), radius: 3)
                }
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 6)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(active ? palette.controlActiveFill : palette.controlFill)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(active ? palette.controlActiveBorder : palette.cardBorder, lineWidth: active ? 0.9 : 0.5)
            )
        }
        .buttonStyle(.plain)
    }

    private func quickStateLabel(_ action: QuickActionID, active: Bool) -> String {
        if action.isMomentary { return "立即执行" }
        if action == .keepDisplayAwake, active, let exp = store.displayAwakeExpiresAt, exp.timeIntervalSinceNow > 0 {
            return "剩余 \(TimeFormat.compact(exp.timeIntervalSinceNow))"
        }
        return active ? "已开启" : "已关闭"
    }
}
