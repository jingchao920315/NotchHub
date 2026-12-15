import SwiftUI

#if canImport(WidgetKit)
import WidgetKit
#endif

// MARK: - 颜色解析辅助

extension Color {
    init(widgetHex: String, fallback: Color = Color(red: 0.51, green: 0.55, blue: 0.97)) {
        let cleaned = widgetHex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&int), cleaned.count == 6 else {
            self = fallback
            return
        }
        let r = Double((int >> 16) & 0xFF) / 255.0
        let g = Double((int >> 8) & 0xFF) / 255.0
        let b = Double(int & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

// MARK: - 系统同款 2×2 圆环单元（兼容桌面浅色/深色/清晰调色模式）

public struct NotchWidgetRingCell: View {
    public let symbol: String?
    public let progress: Double? // 0...1，nil 为空圆环占位
    public let color: Color
    public let badgeSymbol: String?
    public let captionText: String?
    public let showLabels: Bool

    @Environment(\.colorScheme) private var colorScheme

    public init(
        symbol: String?,
        progress: Double?,
        color: Color,
        badgeSymbol: String? = nil,
        captionText: String? = nil,
        showLabels: Bool = true
    ) {
        self.symbol = symbol
        self.progress = progress
        self.color = color
        self.badgeSymbol = badgeSymbol
        self.captionText = captionText
        self.showLabels = showLabels
    }

    public var body: some View {
        let isDark = colorScheme == .dark
        let trackColor = isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.11)

        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let lineW = max(4.6, side * 0.088)

            ZStack {
                Circle()
                    .stroke(trackColor, lineWidth: lineW)

                if let progress {
                    Circle()
                        .trim(from: 0, to: min(1.0, max(0.02, progress)))
                        .stroke(color, style: StrokeStyle(lineWidth: lineW, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .applyWidgetAccentable()

                    if let symbol {
                        VStack(spacing: 1) {
                            Image(systemName: symbol)
                                .font(.system(size: showLabels && captionText != nil ? side * 0.27 : side * 0.34, weight: .medium))
                                .foregroundStyle(.primary.opacity(0.92))
                                .symbolRenderingMode(.hierarchical)

                            if showLabels, let captionText {
                                Text(captionText)
                                    .font(.system(size: max(8.5, side * 0.145), weight: .semibold, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.primary.opacity(0.84))
                                    .lineLimit(1)
                            }
                        }
                    }

                    if let badgeSymbol {
                        Image(systemName: badgeSymbol)
                            .font(.system(size: max(7, side * 0.13), weight: .bold))
                            .foregroundStyle(isDark ? .black : .white)
                            .padding(3)
                            .background(color, in: Circle())
                            .offset(x: side * 0.33, y: -side * 0.33)
                    }
                }
            }
            .frame(width: side, height: side)
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

private extension View {
    @ViewBuilder
    func applyWidgetAccentable() -> some View {
        #if canImport(WidgetKit)
        if #available(macOS 14.0, *) {
            self.widgetAccentable()
        } else {
            self
        }
        #else
        self
        #endif
    }
}

// MARK: - 1. 设备电量圆环小组件（2×2 · 兼容 macOS 原生电池外观）

public struct NotchDeviceRingsCardView: View {
    public let snapshot: WidgetSnapshot

    public init(snapshot: WidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let cells = buildCells()
        VStack(spacing: 10) {
            HStack(spacing: 10) {
                cells[0]
                cells[1]
            }
            HStack(spacing: 10) {
                cells[2]
                cells[3]
            }
        }
    }

    private func buildCells() -> [NotchWidgetRingCell] {
        var result: [NotchWidgetRingCell] = []

        // Slot 0: MacBook 主机
        let macPct = snapshot.hasBattery ? snapshot.batteryPercent : 100
        result.append(
            NotchWidgetRingCell(
                symbol: "laptopcomputer",
                progress: Double(macPct) / 100.0,
                color: batteryColor(percent: macPct, isCharging: snapshot.isCharging),
                badgeSymbol: snapshot.isCharging ? "bolt.fill" : nil,
                captionText: snapshot.hasBattery ? "\(snapshot.batteryPercent)%" : "AC",
                showLabels: snapshot.showRingLabels
            )
        )

        // Slots 1-3: 已连接的蓝牙/系统配件（对齐 macOS 原生电池小组件色阶）
        for idx in 0..<3 {
            if idx < snapshot.bluetoothDevices.count {
                let dev = snapshot.bluetoothDevices[idx]
                result.append(
                    NotchWidgetRingCell(
                        symbol: dev.symbol,
                        progress: Double(dev.batteryPercent) / 100.0,
                        color: batteryColor(percent: dev.batteryPercent, isCharging: dev.isCharging, lowWarn: dev.lowWarnLevel),
                        badgeSymbol: dev.isCharging ? "bolt.fill" : nil,
                        captionText: "\(dev.batteryPercent)%",
                        showLabels: snapshot.showRingLabels
                    )
                )
            } else {
                result.append(NotchWidgetRingCell(symbol: nil, progress: nil, color: .clear, showLabels: snapshot.showRingLabels))
            }
        }
        return result
    }

    private func batteryColor(percent: Int, isCharging: Bool, lowWarn: Int = 20) -> Color {
        if percent <= 10 && !isCharging { return Color(red: 0.98, green: 0.32, blue: 0.36) }
        if percent <= lowWarn && !isCharging { return Color(red: 0.98, green: 0.75, blue: 0.14) }
        return Color(red: 0.16, green: 0.84, blue: 0.41)
    }
}

// MARK: - 通用底边进度胶囊（复刻截图样式：左标签 + 右百分比 + 贴底圆角进度线）

public struct QuotaWindowBadge: View {
    public let label: String
    public let percent: Double?
    public var barColor: Color = Color(red: 0.24, green: 0.52, blue: 0.96)
    public var compact: Bool = false
    public var height: CGFloat? = nil

    @Environment(\.colorScheme) private var colorScheme

    public init(
        label: String,
        percent: Double?,
        barColor: Color = Color(red: 0.24, green: 0.52, blue: 0.96),
        compact: Bool = false,
        height: CGFloat? = nil
    ) {
        self.label = label
        self.percent = percent
        self.barColor = barColor
        self.compact = compact
        self.height = height
    }

    public var body: some View {
        let isDark = colorScheme == .dark
        let radius: CGFloat = compact ? 5.5 : 7.0
        let resolvedHeight = height ?? (compact ? 21.0 : 27.0)
        let barH: CGFloat = compact ? 2.4 : 3.0
        let ratio = min(1.0, max(0.0, (percent ?? 0) / 100.0))
        let pillBg = isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.065)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        ZStack(alignment: .bottomLeading) {
            pillBg

            // 内容层：左标签 + 右等宽粗体百分比
            HStack(spacing: 3) {
                Text(label)
                    .font(.system(size: compact ? 9.5 : 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Spacer(minLength: 2)

                Text(percent.map { "\(Int($0.rounded()))%" } ?? "—")
                    .font(.system(size: compact ? 10.5 : 12.5, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(percent == nil ? .tertiary : .primary)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            .padding(.horizontal, compact ? 6 : 9)
            .padding(.bottom, barH * 0.65)
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            // 贴底进胶囊圆角的进度条
            if let percent, percent > 0 {
                GeometryReader { geo in
                    Rectangle()
                        .fill(barColor)
                        .frame(width: max(3, geo.size.width * ratio), height: barH)
                        .applyWidgetAccentable()
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                }
            }
        }
        .frame(height: resolvedHeight)
        .clipShape(shape)
    }
}

// MARK: - 2. AI 额度看板小组件（2×2 · 底边进度胶囊样式）

public struct NotchAIRingsCardView: View {
    public let snapshot: WidgetSnapshot

    public init(snapshot: WidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let barBlue = Color(red: 0.24, green: 0.52, blue: 0.96)
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(barBlue)
                Text("AI 额度")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.primary)
                Spacer()
                Text(snapshot.todayCostText)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }

            providerBlock(snapshot.antigravity, barColor: barBlue)
            providerBlock(snapshot.codex, barColor: barBlue)
            providerBlock(snapshot.claude, barColor: barBlue)
        }
    }

    private func providerBlock(_ p: WidgetAIProvider, barColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 2.5) {
            Text(p.name)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(p.installed ? .primary : .tertiary)
                .lineLimit(1)

            HStack(spacing: 5) {
                QuotaWindowBadge(
                    label: "5h",
                    percent: p.installed ? p.fiveHourPercent : nil,
                    barColor: barColor,
                    compact: true,
                    height: 19
                )
                QuotaWindowBadge(
                    label: "周",
                    percent: p.installed ? p.weeklyPercent : nil,
                    barColor: barColor,
                    compact: true,
                    height: 19
                )
            }
        }
    }
}

// MARK: - 3. 系统性能圆环小组件（2×2 · CPU / GPU / RAM / 温度或磁盘）

public struct NotchSystemRingsCardView: View {
    public let snapshot: WidgetSnapshot

    public init(snapshot: WidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let accent = Color(widgetHex: snapshot.accentHex)
        let hasTemp = snapshot.cpuTemp != nil
        let temp = snapshot.cpuTemp ?? 0
        let fourthProgress = hasTemp ? min(1.0, max(0.05, temp / 105.0)) : snapshot.diskPercent / 100.0
        let fourthColor: Color = hasTemp
            ? (temp >= 85 ? Color(red: 0.98, green: 0.44, blue: 0.52)
                : (temp >= 68 ? Color(red: 0.98, green: 0.75, blue: 0.14)
                    : Color(red: 0.20, green: 0.83, blue: 0.60)))
            : Color(red: 0.37, green: 0.92, blue: 0.83)

        VStack(spacing: 10) {
            HStack(spacing: 10) {
                NotchWidgetRingCell(
                    symbol: "cpu",
                    progress: snapshot.cpuPercent / 100.0,
                    color: accent,
                    captionText: "\(Int(snapshot.cpuPercent.rounded()))%",
                    showLabels: snapshot.showRingLabels
                )
                NotchWidgetRingCell(
                    symbol: "square.stack.3d.up.fill",
                    progress: snapshot.gpuPercent / 100.0,
                    color: Color(red: 0.49, green: 0.83, blue: 0.99),
                    captionText: "\(Int(snapshot.gpuPercent.rounded()))%",
                    showLabels: snapshot.showRingLabels
                )
            }
            HStack(spacing: 10) {
                NotchWidgetRingCell(
                    symbol: "memorychip",
                    progress: snapshot.memoryPercent / 100.0,
                    color: Color(red: 0.77, green: 0.71, blue: 0.99),
                    captionText: "\(Int(snapshot.memoryPercent.rounded()))%",
                    showLabels: snapshot.showRingLabels
                )
                NotchWidgetRingCell(
                    symbol: hasTemp ? "thermometer.medium" : "internaldrive.fill",
                    progress: fourthProgress,
                    color: fourthColor,
                    captionText: hasTemp ? "\(Int(temp.rounded()))°" : "\(Int(snapshot.diskPercent.rounded()))%",
                    showLabels: snapshot.showRingLabels
                )
            }
        }
    }
}

// MARK: - 4. 全能聚合中组件（系统 4×2 比例）

public struct NotchDashboardMediumCardView: View {
    public let snapshot: WidgetSnapshot

    public init(snapshot: WidgetSnapshot) {
        self.snapshot = snapshot
    }

    public var body: some View {
        let accent = Color(widgetHex: snapshot.accentHex)
        let green = Color(red: 0.20, green: 0.83, blue: 0.60)
        let barBlue = Color(red: 0.24, green: 0.52, blue: 0.96)

        HStack(spacing: 10) {
            // 左侧：硬件核心指标 + 网络 / 蓝牙电量
            VStack(alignment: .leading, spacing: 7) {
                HStack(spacing: 4) {
                    Image(systemName: "laptopcomputer")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(accent)
                    Text("NotchHub")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 2)
                    Text(snapshot.hasBattery ? "\(snapshot.batteryPercent)%" : "AC")
                        .font(.system(size: 9.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(green)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1.5)
                        .background(green.opacity(0.16), in: Capsule())
                        .fixedSize(horizontal: true, vertical: false)
                }

                metricBar(
                    label: "CPU",
                    value: "\(Int(snapshot.cpuPercent.rounded()))%",
                    extra: snapshot.cpuTemp.map { "\(Int($0.rounded()))°" },
                    progress: snapshot.cpuPercent / 100.0,
                    color: accent
                )
                metricBar(
                    label: "GPU",
                    value: "\(Int(snapshot.gpuPercent.rounded()))%",
                    extra: nil,
                    progress: snapshot.gpuPercent / 100.0,
                    color: Color(red: 0.49, green: 0.83, blue: 0.99)
                )
                metricBar(
                    label: "内存",
                    value: "\(Int(snapshot.memoryPercent.rounded()))%",
                    extra: snapshot.memoryUsedText,
                    progress: snapshot.memoryPercent / 100.0,
                    color: Color(red: 0.77, green: 0.71, blue: 0.99)
                )

                Spacer(minLength: 0)

                HStack(spacing: 5) {
                    Label(snapshot.netDownText, systemImage: "arrow.down")
                        .font(.system(size: 9, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    if let firstBT = snapshot.bluetoothDevices.first {
                        Label("\(firstBT.batteryPercent)%", systemImage: firstBT.symbol)
                            .font(.system(size: 9, weight: .medium))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .frame(width: 128)

            Rectangle()
                .fill(Color.primary.opacity(0.10))
                .frame(width: 1)
                .padding(.vertical, 3)

            // 右侧：AI 额度胶囊概览 + 底部状态
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("AI 额度", systemImage: "sparkles")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(snapshot.todayTokensText) · \(snapshot.todayCostText)")
                        .font(.system(size: 9, weight: .medium))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                aiPillRow(snapshot.antigravity, shortName: "AGY", barColor: barBlue)
                aiPillRow(snapshot.codex, shortName: "Codex", barColor: barBlue)
                aiPillRow(snapshot.claude, shortName: "Claude", barColor: barBlue)

                Spacer(minLength: 0)

                HStack(spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: snapshot.displayAwake ? "lightbulb.fill" : "lightbulb")
                            .font(.system(size: 9.5, weight: .semibold))
                        Text(snapshot.displayAwake ? "常亮中" : "正常休眠")
                            .font(.system(size: 9.5, weight: .semibold))
                    }
                    .foregroundStyle(snapshot.displayAwake ? Color(red: 0.98, green: 0.75, blue: 0.14) : .secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2.5)
                    .background(
                        (snapshot.displayAwake ? Color(red: 0.98, green: 0.75, blue: 0.14).opacity(0.16) : Color.primary.opacity(0.08)),
                        in: Capsule()
                    )

                    Spacer()

                    Text(snapshot.wifiLabel)
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func metricBar(label: String, value: String, extra: String?, progress: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2.5) {
            HStack(spacing: 4) {
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                if let extra {
                    Text(extra)
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                        .monospacedDigit()
                }
                Text(value)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.10))
                    Capsule()
                        .fill(color)
                        .frame(width: max(4, geo.size.width * min(1, max(0, progress))))
                        .applyWidgetAccentable()
                }
            }
            .frame(height: 4)
        }
    }

    private func aiPillRow(_ p: WidgetAIProvider, shortName: String, barColor: Color) -> some View {
        HStack(spacing: 5) {
            Text(shortName)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(p.installed ? .primary : .tertiary)
                .frame(width: 44, alignment: .leading)
                .lineLimit(1)

            QuotaWindowBadge(
                label: "5h",
                percent: p.installed ? p.fiveHourPercent : nil,
                barColor: barColor,
                compact: true,
                height: 21
            )

            QuotaWindowBadge(
                label: "周",
                percent: p.installed ? p.weeklyPercent : nil,
                barColor: barColor,
                compact: true,
                height: 21
            )
        }
    }
}
