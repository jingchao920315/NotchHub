import AppKit
import CoreModel
import SystemKit

// MARK: - 颜色 Hex 解析

extension NSColor {
    convenience init(hex: String, fallback: NSColor = .labelColor) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        guard Scanner(string: cleaned).scanHexInt64(&int), cleaned.count == 6 else {
            self.init(cgColor: fallback.cgColor)!
            return
        }
        let r = CGFloat((int >> 16) & 0xFF) / 255.0
        let g = CGFloat((int >> 8) & 0xFF) / 255.0
        let b = CGFloat(int & 0xFF) / 255.0
        self.init(srgbRed: r, green: g, blue: b, alpha: 1.0)
    }
}

// MARK: - 原生 NSImage 菜单栏渲染器（支持 3 种风格，兼容 macOS 14–26）

enum MenuBarImageRenderer {
    static func trioSize(for style: MenuBarStyle) -> NSSize {
        switch style {
        case .capsule: NSSize(width: 50, height: 22)
        case .dualRing: NSSize(width: 26, height: 22)
        case .compact: NSSize(width: 28, height: 22)
        }
    }

    static func renderTrio(state: TrioIconNSView.State, appearance: NSAppearance) -> NSImage {
        let size = trioSize(for: state.style)
        let img = NSImage(size: size, flipped: false) { bounds in
            appearance.performAsCurrentDrawingAppearance {
                drawTrio(in: bounds, state: state, appearance: appearance)
            }
            return true
        }
        img.isTemplate = false
        return img
    }

    static func renderInstance(
        layout: MenuBarInstance.Layout,
        topPieces: [InstanceNSView.RowPiece],
        bottomPieces: [InstanceNSView.RowPiece],
        appearance: NSAppearance
    ) -> NSImage {
        let width = max(24, ceil(requiredWidth(layout: layout, topPieces: topPieces, bottomPieces: bottomPieces)))
        let size = NSSize(width: width, height: 22)
        let img = NSImage(size: size, flipped: false) { bounds in
            appearance.performAsCurrentDrawingAppearance {
                drawInstance(in: bounds, layout: layout, topPieces: topPieces, bottomPieces: bottomPieces, appearance: appearance)
            }
            return true
        }
        img.isTemplate = false
        return img
    }

    // MARK: 统一样式分发

    static func drawTrio(in bounds: NSRect, state: TrioIconNSView.State, appearance: NSAppearance) {
        switch state.style {
        case .capsule:
            drawCapsule(in: bounds, state: state, appearance: appearance)
        case .dualRing:
            drawDualRing(in: bounds, state: state, appearance: appearance)
        case .compact:
            drawCompact(in: bounds, state: state, appearance: appearance)
        }
    }

    // MARK: 样式 1：现代胶囊（默认）

    private static func drawCapsule(in bounds: NSRect, state: TrioIconNSView.State, appearance: NSAppearance) {
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let fg: NSColor = isDark ? .white : .black

        // 外框微透明胶囊
        let pillRect = bounds.insetBy(dx: 1.0, dy: 2.0)
        let pill = NSBezierPath(roundedRect: pillRect, xRadius: 8.5, yRadius: 8.5)
        fg.withAlphaComponent(isDark ? 0.12 : 0.08).setFill()
        pill.fill()
        fg.withAlphaComponent(isDark ? 0.24 : 0.18).setStroke()
        pill.lineWidth = 0.8
        pill.stroke()

        // 左侧：电池竖条 + 百分比
        let batColor = resolvedBatteryColor(state: state, fg: fg)
        let barTrack = NSBezierPath(roundedRect: NSRect(x: 6.0, y: 5.5, width: 3.4, height: 11.0), xRadius: 1.5, yRadius: 1.5)
        fg.withAlphaComponent(0.22).setFill()
        barTrack.fill()

        let pct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        let fillH = max(2.2, 11.0 * pct)
        let barFill = NSBezierPath(roundedRect: NSRect(x: 6.0, y: 5.5, width: 3.4, height: fillH), xRadius: 1.5, yRadius: 1.5)
        batColor.setFill()
        barFill.fill()

        let pctStr = (state.hasBattery ? "\(state.batteryPercent)" : "AC") as NSString
        let pctAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 9.0, weight: .semibold),
            .foregroundColor: fg.withAlphaComponent(0.92),
        ]
        let pctSz = pctStr.size(withAttributes: pctAttrs)
        pctStr.draw(at: CGPoint(x: 11.5, y: bounds.midY - pctSz.height / 2), withAttributes: pctAttrs)

        // 右侧：状态图标（常亮开启时优先提示亮灯，否则耳机/Wi-Fi）
        let (symName, symPalette) = statusSymbol(state: state, isDark: isDark, fg: fg)
        let cfg = NSImage.SymbolConfiguration(pointSize: 8.8, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: symPalette))
        if let sym = NSImage(systemSymbolName: symName, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
            let sz = sym.size
            sym.draw(in: NSRect(x: bounds.maxX - 18.5 - sz.width / 2, y: bounds.midY - sz.height / 2 + 0.3, width: sz.width, height: sz.height))
        }

        // 最右侧：AI 额度指示圆点
        let aiDotColor = aiSemanticNSColor(percent: state.highestAI5hPercent)
        let dot = NSBezierPath(ovalIn: NSRect(x: bounds.maxX - 9.2, y: bounds.midY - 2.3, width: 4.6, height: 4.6))
        aiDotColor.setFill()
        dot.fill()

        // 胶囊底部微细音量条
        let vol = state.audioMuted ? 0 : CGFloat(min(1, max(0, state.audioVolume)))
        if vol > 0 {
            let volW = max(3.0, (pillRect.width - 14) * vol)
            let volColor: NSColor = state.audioBluetooth
                ? NSColor(srgbRed: 0.16, green: 0.58, blue: 1.0, alpha: 1.0)
                : fg.withAlphaComponent(0.45)
            let volPath = NSBezierPath(roundedRect: NSRect(x: pillRect.minX + 7, y: pillRect.minY + 1.0, width: volW, height: 1.2), xRadius: 0.6, yRadius: 0.6)
            volColor.setFill()
            volPath.fill()
        }
    }

    // MARK: 样式 2：电量 + AI 双环

    private static func drawDualRing(in bounds: NSRect, state: TrioIconNSView.State, appearance: NSAppearance) {
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let fg: NSColor = isDark ? .white : .black
        let center = CGPoint(x: bounds.midX, y: bounds.midY)

        // 外环：系统电量
        let outerR: CGFloat = 8.6
        let outerTrack = NSBezierPath()
        outerTrack.lineWidth = 2.2
        outerTrack.appendArc(withCenter: center, radius: outerR, startAngle: 0, endAngle: 360, clockwise: false)
        fg.withAlphaComponent(isDark ? 0.24 : 0.18).setStroke()
        outerTrack.stroke()

        let batPct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        if batPct > 0 {
            let outerVal = NSBezierPath()
            outerVal.lineWidth = 2.2
            outerVal.lineCapStyle = .round
            outerVal.appendArc(withCenter: center, radius: outerR, startAngle: 90, endAngle: 90 - 360 * batPct, clockwise: true)
            resolvedBatteryColor(state: state, fg: fg).setStroke()
            outerVal.stroke()
        }

        // 内环：最高活跃 AI 5h 额度
        let innerR: CGFloat = 5.0
        let innerTrack = NSBezierPath()
        innerTrack.lineWidth = 2.0
        innerTrack.appendArc(withCenter: center, radius: innerR, startAngle: 0, endAngle: 360, clockwise: false)
        fg.withAlphaComponent(isDark ? 0.22 : 0.16).setStroke()
        innerTrack.stroke()

        let aiPct = CGFloat(min(100, max(0, state.highestAI5hPercent))) / 100.0
        if aiPct > 0 {
            let innerVal = NSBezierPath()
            innerVal.lineWidth = 2.0
            innerVal.lineCapStyle = .round
            innerVal.appendArc(withCenter: center, radius: innerR, startAngle: 90, endAngle: 90 - 360 * aiPct, clockwise: true)
            aiSemanticNSColor(percent: state.highestAI5hPercent).setStroke()
            innerVal.stroke()
        }

        // 中心状态点：常亮黄 / 蓝牙蓝 / 正常前景
        let dotColor: NSColor = state.isDisplayAwake
            ? NSColor(srgbRed: 1.0, green: 0.78, blue: 0.18, alpha: 1.0)
            : (state.audioBluetooth ? NSColor(srgbRed: 0.16, green: 0.58, blue: 1.0, alpha: 1.0) : fg.withAlphaComponent(0.9))
        let dot = NSBezierPath(ovalIn: NSRect(x: center.x - 1.7, y: center.y - 1.7, width: 3.4, height: 3.4))
        dotColor.setFill()
        dot.fill()
    }

    // MARK: 样式 3：经典紧凑三合一

    private static func drawCompact(in bounds: NSRect, state: TrioIconNSView.State, appearance: NSAppearance) {
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let fg: NSColor = isDark ? .white : .black
        let mutedFg = fg.withAlphaComponent(isDark ? 0.30 : 0.24)

        let center = CGPoint(x: bounds.midX, y: 10.2)
        let radius: CGFloat = 9.0
        let startDeg: CGFloat = 205
        let endDeg: CGFloat = -25
        let spanDeg: CGFloat = 230

        let trackPath = NSBezierPath()
        trackPath.lineWidth = state.ringWidth
        trackPath.lineCapStyle = .round
        trackPath.appendArc(withCenter: center, radius: radius, startAngle: startDeg, endAngle: endDeg, clockwise: true)
        mutedFg.setStroke()
        trackPath.stroke()

        let pct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        if pct > 0 {
            let arcColor = resolvedBatteryColor(state: state, fg: fg)
            let currentEnd = startDeg - spanDeg * pct
            let valPath = NSBezierPath()
            valPath.lineWidth = state.ringWidth
            valPath.lineCapStyle = .round
            valPath.appendArc(withCenter: center, radius: radius, startAngle: startDeg, endAngle: currentEnd, clockwise: true)
            arcColor.setStroke()
            valPath.stroke()
        }

        if state.showPercent && state.hasBattery {
            let text = "\(state.batteryPercent)" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 6.2, weight: .bold),
                .foregroundColor: fg.withAlphaComponent(0.92),
            ]
            let sz = text.size(withAttributes: attrs)
            text.draw(at: CGPoint(x: bounds.midX - sz.width / 2, y: bounds.height - sz.height - 0.5), withAttributes: attrs)
        }

        let (symbolName, palette) = statusSymbol(state: state, isDark: isDark, fg: fg)
        let cfg = NSImage.SymbolConfiguration(pointSize: 9.0, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: palette))
        if let sym = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?.withSymbolConfiguration(cfg) {
            let sz = sym.size
            let yOffset: CGFloat = state.showPercent && state.hasBattery ? 5.2 : 6.5
            sym.draw(in: NSRect(x: bounds.midX - sz.width / 2, y: yOffset, width: sz.width, height: sz.height))
        }

        let barW: CGFloat = 15.0
        let barH: CGFloat = 2.1
        let barX = bounds.midX - barW / 2
        let barY: CGFloat = 1.8
        let barTrack = NSBezierPath(roundedRect: NSRect(x: barX, y: barY, width: barW, height: barH), xRadius: 1, yRadius: 1)
        mutedFg.setFill()
        barTrack.fill()

        let vol = state.audioMuted ? 0 : CGFloat(min(1, max(0, state.audioVolume)))
        if vol > 0 {
            let fillColor: NSColor = state.audioBluetooth
                ? NSColor(srgbRed: 0.04, green: 0.52, blue: 1.0, alpha: 1.0)
                : fg.withAlphaComponent(0.9)
            let fillW = max(2.0, barW * vol)
            let barFill = NSBezierPath(roundedRect: NSRect(x: barX, y: barY, width: fillW, height: barH), xRadius: 1, yRadius: 1)
            fillColor.setFill()
            barFill.fill()
        }
    }

    // MARK: 颜色与符号辅助

    private static func resolvedBatteryColor(state: TrioIconNSView.State, fg: NSColor) -> NSColor {
        if state.batteryState == .discharging {
            let hex = state.colors.dischargingHex.lowercased()
            return (hex == "#111111" || hex == "#000000") ? fg : NSColor(hex: state.colors.dischargingHex, fallback: fg)
        }
        return NSColor(hex: state.colors.hex(for: state.batteryState), fallback: fg)
    }

    private static func aiSemanticNSColor(percent: Double) -> NSColor {
        if percent >= 90 { return NSColor(srgbRed: 1.0, green: 0.28, blue: 0.26, alpha: 1.0) }
        if percent >= 70 { return NSColor(srgbRed: 1.0, green: 0.62, blue: 0.14, alpha: 1.0) }
        return NSColor(srgbRed: 0.18, green: 0.82, blue: 0.45, alpha: 1.0)
    }

    private static func statusSymbol(state: TrioIconNSView.State, isDark: Bool, fg: NSColor) -> (String, [NSColor]) {
        if state.isDisplayAwake {
            return ("sun.max.fill", [NSColor(srgbRed: 1.0, green: 0.78, blue: 0.18, alpha: 1.0), fg])
        }
        if state.audioBluetooth {
            let lower = state.activeAudioDeviceName.lowercased()
            let sym = lower.contains("airpods max") ? "airpodsmax" : (lower.contains("airpods") ? "airpodspro" : "headphones")
            return (sym, [fg, fg])
        }
        if !state.wifiPowered {
            let palette = isDark
                ? [NSColor(srgbRed: 1.0, green: 0.68, blue: 0.22, alpha: 1.0), NSColor.white.withAlphaComponent(0.82)]
                : [NSColor(srgbRed: 0.88, green: 0.46, blue: 0.05, alpha: 1.0), NSColor.black.withAlphaComponent(0.62)]
            return ("wifi.slash", palette)
        }
        if state.wifiConnected {
            return ("wifi", [fg, fg])
        }
        let weak = isDark
            ? [NSColor.white.withAlphaComponent(0.85), NSColor.white.withAlphaComponent(0.72)]
            : [NSColor.black.withAlphaComponent(0.68), NSColor.black.withAlphaComponent(0.55)]
        return ("wifi", weak)
    }

    // MARK: 自定义实例布局与绘制

    static func fontSizes(for layout: MenuBarInstance.Layout) -> (top: CGFloat, bottom: CGFloat) {
        switch layout {
        case .single: (11.0, 11.0)
        case .double: (9.0, 9.0)
        case .topLarge: (10.5, 7.6)
        case .bottomLarge: (7.6, 10.5)
        }
    }

    static func requiredWidth(
        layout: MenuBarInstance.Layout,
        topPieces: [InstanceNSView.RowPiece],
        bottomPieces: [InstanceNSView.RowPiece]
    ) -> CGFloat {
        let (topSize, bottomSize) = fontSizes(for: layout)
        if layout == .single {
            return measureRow(topPieces + bottomPieces, fontSize: topSize) + 8
        }
        return max(measureRow(topPieces, fontSize: topSize), measureRow(bottomPieces, fontSize: bottomSize)) + 8
    }

    private static func measureRow(_ pieces: [InstanceNSView.RowPiece], fontSize: CGFloat) -> CGFloat {
        guard !pieces.isEmpty else { return 0 }
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        var w: CGFloat = 0
        for (idx, piece) in pieces.enumerated() {
            if idx > 0 { w += 2 }
            switch piece.kind {
            case .text(let s):
                w += (s as NSString).size(withAttributes: [.font: font]).width
            case .symbol:
                w += fontSize + 1
            }
        }
        return w
    }

    static func drawInstance(
        in bounds: NSRect,
        layout: MenuBarInstance.Layout,
        topPieces: [InstanceNSView.RowPiece],
        bottomPieces: [InstanceNSView.RowPiece],
        appearance: NSAppearance
    ) {
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let fg: NSColor = isDark ? .white : .black
        let (topSize, bottomSize) = fontSizes(for: layout)

        if layout == .single {
            let all = topPieces + bottomPieces
            let totalW = measureRow(all, fontSize: topSize)
            drawRow(all, fontSize: topSize, startX: (bounds.width - totalW) / 2, yCenter: bounds.midY, color: fg)
        } else {
            let w1 = measureRow(topPieces, fontSize: topSize)
            let w2 = measureRow(bottomPieces, fontSize: bottomSize)
            drawRow(topPieces, fontSize: topSize, startX: (bounds.width - w1) / 2, yCenter: 15.8, color: fg.withAlphaComponent(0.92))
            drawRow(bottomPieces, fontSize: bottomSize, startX: (bounds.width - w2) / 2, yCenter: 6.2, color: fg.withAlphaComponent(0.88))
        }
    }

    private static func drawRow(
        _ pieces: [InstanceNSView.RowPiece],
        fontSize: CGFloat,
        startX: CGFloat,
        yCenter: CGFloat,
        color: NSColor
    ) {
        var x = startX
        let font = NSFont.monospacedDigitSystemFont(ofSize: fontSize, weight: .medium)
        let attrs: [NSAttributedString.Key: Any] = [.font: font, .foregroundColor: color]
        let symCfg = NSImage.SymbolConfiguration(pointSize: fontSize * 0.88, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))

        for (idx, piece) in pieces.enumerated() {
            if idx > 0 { x += 2 }
            switch piece.kind {
            case .text(let s):
                let str = s as NSString
                let sz = str.size(withAttributes: attrs)
                str.draw(at: CGPoint(x: x, y: yCenter - sz.height / 2), withAttributes: attrs)
                x += sz.width
            case .symbol(let name):
                if let sym = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(symCfg) {
                    let sz = sym.size
                    sym.draw(in: NSRect(x: x, y: yCenter - sz.height / 2, width: sz.width, height: sz.height))
                    x += max(fontSize + 1, sz.width)
                }
            }
        }
    }
}

// MARK: - 设置窗口实时预览用 NSView（复用统一绘制内核）

final class TrioIconNSView: NSView {
    struct State {
        var style: MenuBarStyle = .compact
        var batteryPercent: Int = 100
        var hasBattery: Bool = true
        var batteryState: BatterySnapshot.State = .discharging
        var colors: BatteryColors = BatteryColors()
        var ringWidth: CGFloat = 2.4
        var showPercent: Bool = true
        var wifiConnected: Bool = true
        var wifiPowered: Bool = true
        var audioVolume: Double = 0.5
        var audioMuted: Bool = false
        var audioBluetooth: Bool = false
        var activeAudioDeviceName: String = ""
        var highestAI5hPercent: Double = 0
        var isDisplayAwake: Bool = false
    }

    var state = State() { didSet { invalidateIntrinsicContentSize(); needsDisplay = true } }
    var forcedAppearance: NSAppearance? { didSet { needsDisplay = true } }

    override var intrinsicContentSize: NSSize { MenuBarImageRenderer.trioSize(for: state.style) }

    override func draw(_ dirtyRect: NSRect) {
        let app = forcedAppearance ?? effectiveAppearance
        app.performAsCurrentDrawingAppearance {
            MenuBarImageRenderer.drawTrio(in: bounds, state: state, appearance: app)
        }
    }
}

final class InstanceNSView: NSView {
    struct RowPiece {
        enum Kind { case text(String), symbol(String) }
        let kind: Kind
    }

    var layout: MenuBarInstance.Layout = .double { didSet { invalidateAndRedraw() } }
    var topPieces: [RowPiece] = [] { didSet { invalidateAndRedraw() } }
    var bottomPieces: [RowPiece] = [] { didSet { invalidateAndRedraw() } }
    var forcedAppearance: NSAppearance? { didSet { needsDisplay = true } }

    private var cachedWidth: CGFloat = 44
    override var intrinsicContentSize: NSSize { NSSize(width: cachedWidth, height: 22) }

    private func invalidateAndRedraw() {
        let newWidth = max(24, ceil(MenuBarImageRenderer.requiredWidth(layout: layout, topPieces: topPieces, bottomPieces: bottomPieces)))
        if abs(newWidth - cachedWidth) > 0.5 {
            cachedWidth = newWidth
            invalidateIntrinsicContentSize()
            frame.size = intrinsicContentSize
        }
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        let app = forcedAppearance ?? effectiveAppearance
        app.performAsCurrentDrawingAppearance {
            MenuBarImageRenderer.drawInstance(
                in: bounds,
                layout: layout,
                topPieces: topPieces,
                bottomPieces: bottomPieces,
                appearance: app
            )
        }
    }
}

// MARK: - 数据与模型转换辅助

@MainActor
enum MenuBarRenderHelper {
    static func trioState(from store: MetricsStore) -> TrioIconNSView.State {
        let maxAI = store.aiUsage.providers.values
            .compactMap { $0.installed ? $0.fiveHour?.usedPercent : nil }
            .max() ?? 0

        return TrioIconNSView.State(
            style: store.config.menuBarStyle,
            batteryPercent: store.battery.percent,
            hasBattery: store.battery.hasBattery,
            batteryState: store.battery.state,
            colors: store.config.batteryColors,
            ringWidth: CGFloat(store.config.trioRingWidth),
            showPercent: store.config.trioShowPercent,
            wifiConnected: store.connectivity.wifiConnected,
            wifiPowered: store.connectivity.wifiPowered,
            audioVolume: store.audio.output.volume,
            audioMuted: store.audio.output.muted,
            audioBluetooth: store.audio.output.isBluetooth,
            activeAudioDeviceName: store.audio.output.name,
            highestAI5hPercent: maxAI,
            isDisplayAwake: store.displayAwake
        )
    }

    static func pieces(from elements: [MenuBarElement], store: MetricsStore) -> [InstanceNSView.RowPiece] {
        elements.map { el in
            switch el.kind {
            case .token(let t): .init(kind: .text(store.formatToken(t)))
            case .symbol(let s): .init(kind: .symbol(s))
            case .text(let t): .init(kind: .text(t))
            }
        }
    }
}
