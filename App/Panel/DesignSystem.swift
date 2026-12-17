import AppKit
import Charts
import CoreModel
import SwiftUI
import SystemKit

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

/// 胶囊型更新下载进度条（图一风格：柔和暗底 + 主题色微光边框 + 进度渐充 + `↑ 正在下载... 87% · 3.5 MB/s`）
struct UpdateProgressCapsuleView: View {
    let text: String
    let progress: Double?
    let tint: Color
    var symbol: String = "arrow.up"
    var compact: Bool = true

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let clamped = progress.map { min(1.0, max(0.0, $0)) } ?? 0
        HStack(spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: compact ? 10.5 : 11, weight: .semibold))
                .foregroundStyle(tint)

            Text(text)
                .font(.system(size: compact ? 11 : 11.5, weight: .medium).monospacedDigit())
                .foregroundStyle(tint)
                .lineLimit(1)
        }
        .padding(.horizontal, compact ? 11 : 13)
        .padding(.vertical, compact ? 4.5 : 6)
        .background {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule(style: .continuous)
                        .fill(colorScheme == .dark ? Color(red: 0.145, green: 0.155, blue: 0.215) : tint.opacity(0.08))
                    if progress != nil {
                        Rectangle()
                            .fill(tint.opacity(colorScheme == .dark ? 0.22 : 0.16))
                            .frame(width: max(0, geo.size.width * CGFloat(clamped)))
                            .animation(.easeOut(duration: 0.25), value: clamped)
                    }
                }
                .clipShape(Capsule(style: .continuous))
            }
        }
        .overlay(
            Capsule(style: .continuous)
                .strokeBorder(tint.opacity(0.42), lineWidth: 0.9)
        )
    }
}

// MARK: - 顶栏通用控件（图一风格：应用标识 + 图标组 + 更新/下载胶囊）

/// 点击按下回弹（用于所有顶栏按钮，带来轻微的「按压手感」）
struct SpringPressButtonStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.90

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? pressedScale : 1)
            .animation(.spring(response: 0.22, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

/// 顶栏应用标识：悬浮时轻微 3D 倾斜 + 放大 + 主题色微光
struct AppMarkBadge: View {
    let palette: ResolvedPalette
    var size: CGFloat = 27

    @State private var hovering = false

    var body: some View {
        Image("AppMark")
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
            .rotation3DEffect(
                .degrees(hovering ? 12 : 0),
                axis: (x: 0, y: 1, z: 0),
                anchor: .center,
                perspective: 0.42
            )
            .rotationEffect(.degrees(hovering ? -3.5 : 0))
            .scaleEffect(hovering ? 1.08 : 1)
            .shadow(color: .black.opacity(hovering ? 0.34 : 0.22), radius: hovering ? 6 : 3, y: hovering ? 2.5 : 1.2)
            .shadow(color: palette.accent.opacity(hovering ? 0.34 : 0), radius: 8)
            .contentShape(Rectangle())
            .onHover { inside in
                withAnimation(.spring(response: 0.34, dampingFraction: 0.55)) { hovering = inside }
            }
    }
}

/// 顶栏图标按钮：悬浮弹簧放大 + 图标顺时针轻转 + 圆形柔光背景；点击回弹
struct TopBarIconButton: View {
    let symbol: String
    let palette: ResolvedPalette
    var active: Bool = false
    var hoverRotation: Double = 24
    var size: CGFloat = 26
    var help: String = ""
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            ZStack {
                Circle()
                    .fill(hovering || active ? (active ? palette.accent.opacity(0.16) : palette.controlFill) : Color.clear)
                    .overlay(
                        Circle().strokeBorder(
                            active ? palette.accent.opacity(0.45) : (hovering ? palette.cardBorder : Color.clear),
                            lineWidth: 0.75
                        )
                    )
                    .scaleEffect(hovering ? 1.0 : 0.86)
                    .opacity(hovering || active ? 1 : 0)

                Image(systemName: symbol)
                    .font(.system(size: 11.8, weight: .semibold))
                    .foregroundStyle(active ? palette.accent : (hovering ? palette.textPrimary : palette.textSecondary))
                    .rotationEffect(.degrees(hovering ? hoverRotation : 0))
                    .scaleEffect(hovering ? 1.10 : 1)
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
        }
        .buttonStyle(SpringPressButtonStyle())
        .onHover { inside in
            withAnimation(.spring(response: 0.32, dampingFraction: 0.55)) { hovering = inside }
        }
        .help(help)
    }
}

/// 可旋转的 SF Symbol：`isSpinning` 为真时顺时针匀速循环旋转，停止时立即归位（不残留动画）
struct SpinGlyph: View {
    let symbol: String
    let isSpinning: Bool
    let tint: Color
    var size: CGFloat = 12.5
    var weight: Font.Weight = .semibold

    @State private var angle: Double = 0

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size, weight: weight))
            .foregroundStyle(tint)
            .rotationEffect(.degrees(angle))
            .onAppear { syncSpin() }
            .onChange(of: isSpinning) { _, _ in syncSpin() }
    }

    private func syncSpin() {
        if isSpinning {
            angle = 0
            withAnimation(.linear(duration: 0.85).repeatForever(autoreverses: false)) {
                angle = 360
            }
        } else {
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                angle = angle.truncatingRemainder(dividingBy: 360)
            }
        }
    }
}

/// 顶栏「检查更新 / 下载更新」一体化控件
/// - 空闲：圆形图标，点击后顺时针旋转并检测更新（悬浮时预转一下提示可点）
/// - 有更新：变为 `↑ 更新` 胶囊按钮
/// - 下载中：变为进度胶囊 `↑ 正在下载... 42% · 1.2 MB/s`
/// - 校验 / 安装：胶囊态提示；失败可一键重试
struct UpdateConnectControl: View {
    let updateManager: UpdateManager
    let palette: ResolvedPalette
    /// 面板内为 true（胶囊文案更短），设置页为 false
    var compact: Bool = true

    @State private var minimumSpin = false
    @State private var hovering = false
    @State private var resetTask: Task<Void, Never>?

    private var isChecking: Bool {
        if case .checking = updateManager.state { return true }
        return false
    }

    private var isSpinning: Bool { minimumSpin || isChecking }

    var body: some View {
        Group {
            if isSpinning {
                // 点击后先顺时针转满一圈（最小"旋转时长" 0.9s），然后再切到结果态
                spinningCircle(tint: palette.accent, spinning: true)
                    .help("正在检查更新…")
            } else {
                switch updateManager.state {
                case .checking:
                    spinningCircle(tint: palette.accent, spinning: true)
                        .help("正在检查更新…")

            case .upToDate:
                transientPill(text: "已是最新", symbol: "checkmark", tint: palette.success)

            case .available(let manifest):
                AvailableUpdateCapsule(
                    text: compact ? "更新" : "更新 v\(manifest.version)",
                    palette: palette,
                    compact: compact,
                    help: "发现新版本 v\(manifest.version)，点击立即下载并升级"
                ) {
                    updateManager.downloadAndInstallLatest()
                }

            case .downloading(_, let progress, let received, let total, let speed):
                UpdateProgressCapsuleView(
                    text: downloadingText(progress: progress, speed: speed),
                    progress: progress,
                    tint: palette.accent,
                    symbol: "arrow.up",
                    compact: compact
                )
                .help("正在下载 v\(updateManager.availableRelease?.version ?? "")：\(ByteFormat.size(Double(max(0, received)), spaced: true)) / \(ByteFormat.size(Double(max(1, total)), spaced: true))")

            case .verifying:
                UpdateProgressCapsuleView(
                    text: compact ? "校验中…" : "正在校验安装包…",
                    progress: 1.0,
                    tint: palette.accent,
                    symbol: "checkmark.shield",
                    compact: compact
                )

            case .installing:
                UpdateProgressCapsuleView(
                    text: compact ? "安装中…" : "正在安装并重启…",
                    progress: 1.0,
                    tint: palette.accent,
                    symbol: "arrow.triangle.2.circlepath",
                    compact: compact
                )

            case .completedPrompt:
                transientPill(text: "已更新", symbol: "checkmark.circle.fill", tint: palette.success)

            case .failed(let message):
                if updateManager.availableRelease != nil {
                    Button {
                        updateManager.downloadAndInstallLatest()
                    } label: {
                        UpdateProgressCapsuleView(
                            text: compact ? "重试" : "下载失败 · 重试",
                            progress: nil,
                            tint: palette.danger,
                            symbol: "arrow.clockwise",
                            compact: compact
                        )
                    }
                    .buttonStyle(SpringPressButtonStyle())
                    .help(message)
                } else {
                    Button {
                        startManualCheck()
                    } label: {
                        spinningCircle(tint: palette.danger, spinning: false)
                    }
                    .buttonStyle(SpringPressButtonStyle())
                    .help(message)
                }

            case .idle:
                Button {
                    startManualCheck()
                } label: {
                    spinningCircle(tint: hovering ? palette.textPrimary : palette.textSecondary, spinning: isSpinning)
                }
                .buttonStyle(SpringPressButtonStyle())
                .help("检查更新")
                }
            }
        }
        .onChange(of: updateManager.state) { _, newValue in
            scheduleTransientReset(for: newValue)
        }
    }

    // MARK: 组成部件

    private func spinningCircle(tint: Color, spinning: Bool) -> some View {
        ZStack {
            Circle()
                .fill(hovering || spinning ? palette.controlFill : Color.clear)
                .overlay(
                    Circle().strokeBorder(
                        spinning ? palette.accent.opacity(0.42) : (hovering ? palette.cardBorder : Color.clear),
                        lineWidth: 0.75
                    )
                )
                .scaleEffect(hovering || spinning ? 1 : 0.86)
                .opacity(hovering || spinning ? 1 : 0)

            SpinGlyph(
                symbol: "arrow.triangle.2.circlepath",
                isSpinning: spinning,
                tint: tint,
                size: 12.5
            )
            .rotationEffect(.degrees(hovering && !spinning ? 26 : 0))
            .scaleEffect(hovering && !spinning ? 1.08 : 1)
        }
        .frame(width: 26, height: 26)
        .contentShape(Circle())
        .onHover { inside in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.55)) { hovering = inside }
        }
    }

    private func transientPill(text: String, symbol: String, tint: Color) -> some View {
        HStack(spacing: 4) {
            Image(systemName: symbol)
                .font(.system(size: 10, weight: .bold))
            Text(text)
                .font(.system(size: 10.5, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tint.opacity(0.14), in: Capsule(style: .continuous))
        .overlay(Capsule(style: .continuous).strokeBorder(tint.opacity(0.34), lineWidth: 0.8))
        .transition(.scale(scale: 0.82).combined(with: .opacity))
    }

    private func downloadingText(progress: Double, speed: Double) -> String {
        let pct = Int((min(1, max(0, progress)) * 100).rounded())
        let speedText = speed > 0 ? " · \(ByteFormat.rateString(speed))" : ""
        return "正在下载... \(pct)%\(speedText)"
    }

    // MARK: 交互

    /// 点击即顺时针旋转（至少转满一圈），同时请求远端最新版本
    private func startManualCheck() {
        guard !isSpinning else { return }
        withAnimation(.easeOut(duration: 0.16)) { minimumSpin = true }
        updateManager.checkForUpdatesNow(manual: true)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(900))
            withAnimation(.easeOut(duration: 0.22)) { minimumSpin = false }
        }
    }

    /// 「已是最新」等瞬时提示 2.4s 后复位为可再次检查的空闲态
    private func scheduleTransientReset(for state: UpdateState) {
        resetTask?.cancel()
        guard case .upToDate = state else { return }
        resetTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(2400))
            guard !Task.isCancelled else { return }
            updateManager.clearTransientState()
        }
    }
}

/// 发现新版本时的 `↑ 更新` 胶囊（柔光呼吸提示 + 悬浮放大）
private struct AvailableUpdateCapsule: View {
    let text: String
    let palette: ResolvedPalette
    var compact: Bool = true
    var help: String = ""
    let action: () -> Void

    @State private var hovering = false
    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            UpdateProgressCapsuleView(
                text: text,
                progress: nil,
                tint: palette.accent,
                symbol: "arrow.up",
                compact: compact
            )
            .overlay(
                Capsule(style: .continuous)
                    .strokeBorder(palette.accent.opacity(pulse ? 0.70 : 0.34), lineWidth: 0.9)
            )
            .scaleEffect(hovering ? 1.05 : 1)
            .shadow(color: palette.accent.opacity(hovering ? 0.50 : 0.22), radius: hovering ? 10 : 5, y: 1)
        }
        .buttonStyle(SpringPressButtonStyle())
        .onHover { inside in
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { hovering = inside }
        }
        .onAppear {
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                pulse = true
            }
        }
        .help(help)
    }
}

/// 设置窗口顶栏面包屑：`设置 / 外观与图标位置`
struct BreadcrumbLabel: View {
    let parent: String
    let current: String
    let palette: ResolvedPalette

    var body: some View {
        HStack(spacing: 6) {
            Text(parent)
                .font(.system(size: 12.5))
                .foregroundStyle(palette.textSecondary)

            Text("/")
                .font(.system(size: 12.5))
                .foregroundStyle(palette.textMuted.opacity(0.75))

            Text(current)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.textPrimary)
                .id(current)
                .transition(.opacity)
                .lineLimit(1)
        }
        .animation(.easeOut(duration: 0.16), value: current)
    }
}

/// 支持鼠标垂直滚轮转横向滚动、原生横向滚轮与左键拖动的水平滚动容器
struct HorizontalWheelScrollView<Content: View>: NSViewRepresentable {
    @ViewBuilder let content: () -> Content

    func makeCoordinator() -> Coordinator {
        Coordinator(rootView: content())
    }

    func makeNSView(context: Context) -> HorizontalMouseScrollView {
        let scrollView = HorizontalMouseScrollView()
        scrollView.drawsBackground = false
        scrollView.backgroundColor = .clear
        scrollView.hasHorizontalScroller = false
        scrollView.hasVerticalScroller = false
        scrollView.autohidesScrollers = true
        scrollView.horizontalScrollElasticity = .allowed
        scrollView.verticalScrollElasticity = .none
        scrollView.usesPredominantAxisScrolling = false

        let hostingView = context.coordinator.hostingView
        hostingView.translatesAutoresizingMaskIntoConstraints = true
        scrollView.documentView = hostingView
        scrollView.syncDocumentFrame()
        return scrollView
    }

    func updateNSView(_ scrollView: HorizontalMouseScrollView, context: Context) {
        context.coordinator.hostingView.rootView = content()
        context.coordinator.hostingView.invalidateIntrinsicContentSize()
        scrollView.syncDocumentFrame()
    }

    @MainActor
    final class Coordinator {
        let hostingView: NSHostingView<Content>

        init(rootView: Content) {
            self.hostingView = NSHostingView(rootView: rootView)
        }
    }
}

@MainActor
final class HorizontalMouseScrollView: NSScrollView {
    private var panStartOriginX: CGFloat = 0

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        let pan = NSPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        pan.buttonMask = 0x1
        pan.delaysPrimaryMouseButtonEvents = false
        addGestureRecognizer(pan)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: NSSize {
        let height = max(documentView?.fittingSize.height ?? 0, 28)
        return NSSize(width: NSView.noIntrinsicMetric, height: height)
    }

    override func layout() {
        super.layout()
        syncDocumentFrame()
    }

    func syncDocumentFrame() {
        guard let docView = documentView else { return }
        docView.layoutSubtreeIfNeeded()
        let fit = docView.fittingSize
        let targetWidth = max(contentView.bounds.width, fit.width)
        let targetHeight = max(contentView.bounds.height, fit.height)
        if abs(docView.frame.width - targetWidth) > 0.5 || abs(docView.frame.height - targetHeight) > 0.5 {
            docView.frame = NSRect(x: 0, y: 0, width: targetWidth, height: targetHeight)
        }
        let maxOffsetX = max(0, targetWidth - contentView.bounds.width)
        if contentView.bounds.origin.x > maxOffsetX {
            contentView.scroll(to: NSPoint(x: maxOffsetX, y: 0))
            reflectScrolledClipView(contentView)
        }
    }

    override func scrollWheel(with event: NSEvent) {
        guard let docView = documentView else {
            super.scrollWheel(with: event)
            return
        }
        let maxOffsetX = max(0, docView.frame.width - contentView.bounds.width)
        guard maxOffsetX > 0.5 else {
            super.scrollWheel(with: event)
            return
        }

        let dx = event.scrollingDeltaX
        let dy = event.scrollingDeltaY

        // 触控板双指横向滑动或横向滚轮（如拇指滚轮）交由系统原生弹性滚动处理
        if abs(dx) >= abs(dy), abs(dx) > 0.01 {
            super.scrollWheel(with: event)
            return
        }

        // 鼠标垂直滚轮（或光标悬停在本条上方的垂直微调）转换为平滑横向滚动并吞掉事件
        guard abs(dy) > 0.01 else { return }
        let delta = event.hasPreciseScrollingDeltas ? dy : dy * 18.0
        let targetX = min(max(0, contentView.bounds.origin.x - delta), maxOffsetX)
        contentView.scroll(to: NSPoint(x: targetX, y: 0))
        reflectScrolledClipView(contentView)
    }

    @objc private func handlePan(_ recognizer: NSPanGestureRecognizer) {
        guard let docView = documentView else { return }
        let maxOffsetX = max(0, docView.frame.width - contentView.bounds.width)
        guard maxOffsetX > 0.5 else { return }

        switch recognizer.state {
        case .began:
            panStartOriginX = contentView.bounds.origin.x
        case .changed:
            let translationX = recognizer.translation(in: self).x
            let targetX = min(max(0, panStartOriginX - translationX), maxOffsetX)
            contentView.scroll(to: NSPoint(x: targetX, y: 0))
            reflectScrolledClipView(contentView)
        default:
            break
        }
    }
}
