import Charts
import CoreModel
import SwiftUI

// MARK: - Linear / Raycast / Nord 低饱和高级配色系统

struct ResolvedPalette {
    let isDark: Bool
    let accent: Color

    init(theme: AccentTheme, colorScheme: ColorScheme) {
        self.isDark = (colorScheme == .dark)
        switch theme {
        case .indigo:
            self.accent = isDark ? Color(hexRGB: 0x818CF8) : Color(hexRGB: 0x4F46E5)
        case .amber:
            self.accent = isDark ? Color(hexRGB: 0xE5B567) : Color(hexRGB: 0xB47B2B)
        case .emerald:
            self.accent = isDark ? Color(hexRGB: 0x34D399) : Color(hexRGB: 0x059669)
        case .cyan:
            self.accent = isDark ? Color(hexRGB: 0x88C0D0) : Color(hexRGB: 0x0284C7)
        case .system:
            self.accent = isDark ? Color(hexRGB: 0xD4D8E1) : Color(hexRGB: 0x334155)
        }
    }

    // MARK: 分层表面（深曜石 / 瓷白，叠加在 HUD 毛玻璃之上）

    var canvasTint: Color {
        isDark ? Color(hexRGB: 0x0E1015).opacity(0.78) : Color(hexRGB: 0xF5F6F8).opacity(0.82)
    }

    var cardFill: Color {
        isDark ? Color(hexRGB: 0x1A1D26).opacity(0.76) : Color.white.opacity(0.82)
    }

    var cardHoverFill: Color {
        isDark ? Color(hexRGB: 0x222633).opacity(0.88) : Color.white.opacity(0.96)
    }

    var cardBorder: Color {
        isDark ? Color.white.opacity(0.09) : Color(hexRGB: 0x0F172A).opacity(0.08)
    }

    var cardHoverBorder: Color {
        isDark ? Color.white.opacity(0.16) : Color(hexRGB: 0x0F172A).opacity(0.15)
    }

    var controlFill: Color {
        isDark ? Color.white.opacity(0.055) : Color(hexRGB: 0x0F172A).opacity(0.045)
    }

    var controlActiveFill: Color {
        accent.opacity(isDark ? 0.18 : 0.12)
    }

    var controlActiveBorder: Color {
        accent.opacity(isDark ? 0.55 : 0.45)
    }

    // MARK: 文字与中性图标层级

    var textPrimary: Color {
        isDark ? Color(hexRGB: 0xEDEDF2) : Color(hexRGB: 0x111827)
    }

    var textSecondary: Color {
        isDark ? Color(hexRGB: 0x9BA1AE) : Color(hexRGB: 0x64748B)
    }

    var textMuted: Color {
        isDark ? Color(hexRGB: 0x646B78) : Color(hexRGB: 0x94A3B8)
    }

    // MARK: 低饱和数据指标色

    var metricCPU: Color { accent }
    var metricGPU: Color { isDark ? Color(hexRGB: 0x7DD3FC) : Color(hexRGB: 0x0284C7) }
    var metricRAM: Color { isDark ? Color(hexRGB: 0xC4B5FD) : Color(hexRGB: 0x7C3AED) }
    var metricSSD: Color { isDark ? Color(hexRGB: 0x5EEAD4) : Color(hexRGB: 0x0D9488) }
    var metricWired: Color { isDark ? Color(hexRGB: 0xFCD34D) : Color(hexRGB: 0xD97706) }

    // MARK: 克制语义色

    var success: Color { isDark ? Color(hexRGB: 0x34D399) : Color(hexRGB: 0x059669) }
    var warning: Color { isDark ? Color(hexRGB: 0xFBBF24) : Color(hexRGB: 0xD97706) }
    var danger: Color { isDark ? Color(hexRGB: 0xFB7185) : Color(hexRGB: 0xE11D48) }
    var info: Color { isDark ? Color(hexRGB: 0x93C5FD) : Color(hexRGB: 0x2563EB) }

    func quotaColor(for percent: Double) -> Color {
        if percent >= 90 { return danger }
        if percent >= 70 { return warning }
        return success
    }
}

private extension Color {
    init(hexRGB: UInt32) {
        let r = Double((hexRGB >> 16) & 0xFF) / 255.0
        let g = Double((hexRGB >> 8) & 0xFF) / 255.0
        let b = Double(hexRGB & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: 1.0)
    }
}

enum ThemePalette {
    static func accent(for theme: AccentTheme) -> Color {
        switch theme {
        case .indigo: Color(hexRGB: 0x818CF8)
        case .amber: Color(hexRGB: 0xE5B567)
        case .emerald: Color(hexRGB: 0x34D399)
        case .cyan: Color(hexRGB: 0x88C0D0)
        case .system: Color(hexRGB: 0x94A3B8)
        }
    }

    static func quotaColor(for percent: Double) -> Color {
        if percent >= 90 { return Color(hexRGB: 0xFB7185) }
        if percent >= 70 { return Color(hexRGB: 0xFBBF24) }
        return Color(hexRGB: 0x34D399)
    }
}

struct BentoCard<Content: View>: View {
    let palette: ResolvedPalette
    var padding: CGFloat = 12
    var isInteractive: Bool = false
    @ViewBuilder let content: () -> Content
    @State private var hovering = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            content()
        }
        .padding(padding)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(hovering && isInteractive ? palette.cardHoverFill : palette.cardFill)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(hovering && isInteractive ? palette.cardHoverBorder : palette.cardBorder, lineWidth: 0.75)
        )
        .onHover { hovering = $0 }
    }
}

struct SectionHeaderLabel: View {
    let title: String
    var symbol: String? = nil
    var trailing: String? = nil
    let palette: ResolvedPalette

    var body: some View {
        HStack(spacing: 5) {
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.textSecondary)
            }
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.textSecondary)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(palette.textMuted)
                    .monospacedDigit()
            }
        }
    }
}

struct StatusBadge: View {
    let text: String
    var tint: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(tint.opacity(0.14), in: Capsule())
    }
}

struct LinearProgressBar: View {
    let progress: Double   // 0...1
    let tint: Color
    var trackColor: Color = Color.primary.opacity(0.10)
    var height: CGFloat = 5.5

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(trackColor)
                Capsule()
                    .fill(tint)
                    .frame(width: max(progress > 0 ? 3 : 0, geo.size.width * CGFloat(min(1, max(0, progress)))))
                    .animation(.easeOut(duration: 0.25), value: progress)
            }
        }
        .frame(height: height)
    }
}

struct LiveSparkline: View {
    let values: [Double]
    let tint: Color

    var body: some View {
        let pts = values.enumerated().map { (idx: $0.offset, val: $0.element) }
        Chart(pts, id: \.idx) { pt in
            AreaMark(x: .value("T", pt.idx), y: .value("V", pt.val))
                .foregroundStyle(
                    LinearGradient(
                        colors: [tint.opacity(0.32), tint.opacity(0.01)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            LineMark(x: .value("T", pt.idx), y: .value("V", pt.val))
                .foregroundStyle(tint)
                .lineStyle(StrokeStyle(lineWidth: 1.6, lineCap: .round, lineJoin: .round))
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...100)
    }
}

struct KeyValueRow: View {
    let key: String
    let value: String
    let palette: ResolvedPalette

    var body: some View {
        HStack {
            Text(key)
                .font(.system(size: 11.5))
                .foregroundStyle(palette.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .monospacedDigit()
        }
    }
}

/// 240° 开放弧形微光仪表盘（替代生硬实心饼图，居中内嵌读数或标识）
struct ArcGaugeView: View {
    let progress: Double
    let tint: Color
    let palette: ResolvedPalette
    var size: CGFloat = 52
    var lineWidth: CGFloat = 5.0
    var centerText: String? = nil
    var centerFontSize: CGFloat = 12

    private let sweepFraction: Double = 240.0 / 360.0

    var body: some View {
        let clamped = min(1.0, max(0.0, progress))
        let visibleRatio = clamped > 0 ? max(0.04, clamped) : 0
        let trackColor = palette.isDark ? Color.white.opacity(0.09) : Color.black.opacity(0.08)

        ZStack {
            Circle()
                .trim(from: 0, to: sweepFraction)
                .stroke(trackColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(150))

            if visibleRatio > 0 {
                Circle()
                    .trim(from: 0, to: sweepFraction * visibleRatio)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [tint.opacity(0.75), tint]),
                            center: .center,
                            startAngle: .degrees(0),
                            endAngle: .degrees(240)
                        ),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(150))
                    .shadow(color: tint.opacity(palette.isDark ? 0.34 : 0.22), radius: 3.5)
                    .animation(.easeOut(duration: 0.28), value: visibleRatio)
            }

            if let centerText {
                Text(centerText)
                    .font(.system(size: centerFontSize, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                    .padding(.horizontal, lineWidth + 3)
            }
        }
        .frame(width: size, height: size)
    }
}

/// Apple Silicon 分核实时微柱图（直观呈现 P / E 核调度负载）
struct MiniCoreBarsView: View {
    let values: [Double]
    let tint: Color
    let palette: ResolvedPalette

    var body: some View {
        let track = palette.isDark ? Color.white.opacity(0.08) : Color.black.opacity(0.07)
        HStack(alignment: .bottom, spacing: 2.5) {
            ForEach(Array(values.enumerated()), id: \.offset) { _, val in
                let clamped = min(1.0, max(0.08, val))
                GeometryReader { geo in
                    ZStack(alignment: .bottom) {
                        Capsule(style: .continuous)
                            .fill(track)
                        Capsule(style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [tint, tint.opacity(0.65)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: max(2.5, geo.size.height * clamped))
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 14)
        .animation(.easeOut(duration: 0.25), value: values)
    }
}

/// 主题色自定义开关（解决 nonactivatingPanel 下系统 Switch 变成灰色的问题，开启底色与「已接电源」主题色保持一致）
struct AccentSwitchToggle: View {
    @Binding var isOn: Bool
    let palette: ResolvedPalette

    var body: some View {
        Button {
            withAnimation(.spring(response: 0.22, dampingFraction: 0.82)) {
                isOn.toggle()
            }
        } label: {
            ZStack(alignment: isOn ? .trailing : .leading) {
                Capsule(style: .continuous)
                    .fill(isOn ? palette.accent : palette.controlFill)
                    .overlay(
                        Capsule(style: .continuous)
                            .strokeBorder(isOn ? palette.accent.opacity(0.65) : palette.cardBorder, lineWidth: 0.85)
                    )

                Circle()
                    .fill(.white)
                    .frame(width: 14, height: 14)
                    .shadow(color: .black.opacity(0.24), radius: 1.5, y: 0.8)
                    .padding(2)
            }
            .frame(width: 34, height: 18)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
