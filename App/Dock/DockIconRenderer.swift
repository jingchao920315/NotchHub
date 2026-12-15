import AppKit
import CoreModel
import SwiftUI
import SystemKit

// MARK: - 程序坞实时图标渲染状态

struct DockRenderState: Equatable {
    var style: MenuBarStyle
    var accentTheme: AccentTheme
    var batteryPercent: Int
    var hasBattery: Bool
    var batteryState: BatterySnapshot.State
    var colors: BatteryColors
    var ringWidth: CGFloat
    var showPercent: Bool
    var wifiConnected: Bool
    var wifiPowered: Bool
    var audioVolume: Double
    var audioMuted: Bool
    var audioBluetooth: Bool
    var activeAudioDeviceName: String
    var highestAI5hPercent: Double
    var isDisplayAwake: Bool
    var resolvedDark: Bool
    var showBadge: Bool
}

// MARK: - 程序坞 128×128 高清图标绘制内核

enum DockIconRenderer {
    static let canvasSize = NSSize(width: 128, height: 128)

    @MainActor
    static func state(from store: MetricsStore, systemIsDark: Bool) -> DockRenderState {
        let maxAI = store.aiUsage.providers.values
            .compactMap { $0.installed ? $0.fiveHour?.usedPercent : nil }
            .max() ?? 0

        let resolvedDark: Bool = switch store.config.dockAppearance {
        case .system: systemIsDark
        case .dark: true
        case .light: false
        }

        return DockRenderState(
            style: store.config.menuBarStyle,
            accentTheme: store.config.accentTheme,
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
            isDisplayAwake: store.displayAwake,
            resolvedDark: resolvedDark,
            showBadge: store.config.dockShowBadge
        )
    }

    static func render(state: DockRenderState) -> NSImage {
        let img = NSImage(size: canvasSize, flipped: false) { bounds in
            draw(in: bounds, state: state)
            return true
        }
        img.isTemplate = false
        return img
    }

    static func draw(in bounds: NSRect, state: DockRenderState) {
        let squircleRect = NSRect(
            x: bounds.minX + 12,
            y: bounds.minY + 12,
            width: bounds.width - 24,
            height: bounds.height - 24
        )
        let squirclePath = NSBezierPath(roundedRect: squircleRect, xRadius: 23.5, yRadius: 23.5)

        // 1. macOS 光学外阴影与圆角矩形背景板
        NSGraphicsContext.saveGraphicsState()
        let shadow = NSShadow()
        shadow.shadowOffset = NSSize(width: 0, height: -2.5)
        shadow.shadowBlurRadius = 6.0
        shadow.shadowColor = NSColor.black.withAlphaComponent(state.resolvedDark ? 0.42 : 0.24)
        shadow.set()

        let topColor = state.resolvedDark
            ? NSColor(srgbRed: 0.135, green: 0.152, blue: 0.205, alpha: 1.0)
            : NSColor(srgbRed: 0.995, green: 0.996, blue: 1.000, alpha: 1.0)
        let bottomColor = state.resolvedDark
            ? NSColor(srgbRed: 0.068, green: 0.076, blue: 0.110, alpha: 1.0)
            : NSColor(srgbRed: 0.915, green: 0.928, blue: 0.952, alpha: 1.0)

        let gradient = NSGradient(starting: topColor, ending: bottomColor)
        gradient?.draw(in: squirclePath, angle: -90)
        NSGraphicsContext.restoreGraphicsState()

        // 内边缘高光描边
        let rimColor = state.resolvedDark
            ? NSColor.white.withAlphaComponent(0.16)
            : NSColor.black.withAlphaComponent(0.10)
        squirclePath.lineWidth = 1.1
        rimColor.setStroke()
        squirclePath.stroke()

        // 2. 分样式绘制实时状态内核
        switch state.style {
        case .compact:
            drawCompactDock(in: squircleRect, state: state)
        case .capsule:
            drawCapsuleDock(in: squircleRect, state: state)
        case .dualRing:
            drawDualRingDock(in: squircleRect, state: state)
        }
    }

    // MARK: 样式 1：经典三合一高清版

    private static func drawCompactDock(in rect: NSRect, state: DockRenderState) {
        let fg: NSColor = state.resolvedDark ? .white : NSColor(srgbRed: 0.09, green: 0.11, blue: 0.16, alpha: 1.0)
        let trackColor = fg.withAlphaComponent(state.resolvedDark ? 0.18 : 0.13)
        let center = CGPoint(x: rect.midX, y: rect.midY - 2)

        let radius: CGFloat = 34.0
        let lineW = max(6.0, state.ringWidth * 2.7)
        let startDeg: CGFloat = 208
        let endDeg: CGFloat = -28
        let spanDeg: CGFloat = 236

        let track = NSBezierPath()
        track.lineWidth = lineW
        track.lineCapStyle = .round
        track.appendArc(withCenter: center, radius: radius, startAngle: startDeg, endAngle: endDeg, clockwise: true)
        trackColor.setStroke()
        track.stroke()

        let pct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        if pct > 0 {
            let valPath = NSBezierPath()
            valPath.lineWidth = lineW
            valPath.lineCapStyle = .round
            valPath.appendArc(withCenter: center, radius: radius, startAngle: startDeg, endAngle: startDeg - spanDeg * pct, clockwise: true)
            resolvedBatteryColor(state: state, fg: fg).setStroke()
            valPath.stroke()
        }

        // 圆弧内顶部紧凑数字（与外圆弧保持安全间距，绝不压线）
        let showNum = state.showPercent && state.hasBattery
        if showNum {
            let pctText = "\(state.batteryPercent)%" as NSString
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: 11.5, weight: .bold),
                .foregroundColor: fg.withAlphaComponent(0.92),
            ]
            let sz = pctText.size(withAttributes: attrs)
            pctText.draw(at: CGPoint(x: rect.midX - sz.width / 2, y: center.y + 12), withAttributes: attrs)
        }

        // 中心状态符号（Wi-Fi / 耳机 / 常亮太阳）
        let (symName, symPalette) = statusSymbol(state: state, fg: fg)
        let symSize: CGFloat = showNum ? 21 : 27
        let symCfg = NSImage.SymbolConfiguration(pointSize: symSize, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: symPalette))
        if let sym = NSImage(systemSymbolName: symName, accessibilityDescription: nil)?.withSymbolConfiguration(symCfg) {
            let sz = sym.size
            let symY = showNum ? (center.y - sz.height / 2 - 7) : (center.y - sz.height / 2)
            sym.draw(in: NSRect(x: rect.midX - sz.width / 2, y: symY, width: sz.width, height: sz.height))
        }

        // 底部音量滑条
        drawVolumeBar(
            in: NSRect(x: rect.midX - 28, y: rect.minY + 13.5, width: 56, height: 6.0),
            state: state,
            fg: fg,
            trackColor: trackColor
        )
    }

    // MARK: 样式 2：现代胶囊仪表版

    private static func drawCapsuleDock(in rect: NSRect, state: DockRenderState) {
        let fg: NSColor = state.resolvedDark ? .white : NSColor(srgbRed: 0.09, green: 0.11, blue: 0.16, alpha: 1.0)
        let trackColor = fg.withAlphaComponent(state.resolvedDark ? 0.18 : 0.13)

        // 上半部：电池柱 + 大数字 + 连接图标
        let batRect = NSRect(x: rect.minX + 15, y: rect.midY + 4, width: 10, height: 34)
        let batTrack = NSBezierPath(roundedRect: batRect, xRadius: 4.5, yRadius: 4.5)
        trackColor.setFill()
        batTrack.fill()

        let batPct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        let batFillH = max(6, batRect.height * batPct)
        let batFill = NSBezierPath(
            roundedRect: NSRect(x: batRect.minX, y: batRect.minY, width: batRect.width, height: batFillH),
            xRadius: 4.5,
            yRadius: 4.5
        )
        resolvedBatteryColor(state: state, fg: fg).setFill()
        batFill.fill()

        let pctStr = (state.hasBattery ? "\(state.batteryPercent)" : "AC") as NSString
        let pctAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 25, weight: .bold),
            .foregroundColor: fg,
        ]
        let pctSz = pctStr.size(withAttributes: pctAttrs)
        pctStr.draw(at: CGPoint(x: rect.minX + 31, y: batRect.midY - pctSz.height / 2), withAttributes: pctAttrs)

        let (symName, symPalette) = statusSymbol(state: state, fg: fg)
        let symCfg = NSImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: symPalette))
        if let sym = NSImage(systemSymbolName: symName, accessibilityDescription: nil)?.withSymbolConfiguration(symCfg) {
            let sz = sym.size
            sym.draw(in: NSRect(x: rect.maxX - 15 - sz.width, y: batRect.midY - sz.height / 2, width: sz.width, height: sz.height))
        }

        // 中部：AI 额度胶囊进度条
        let aiPill = NSRect(x: rect.minX + 15, y: rect.minY + 29, width: rect.width - 30, height: 14)
        let aiBg = NSBezierPath(roundedRect: aiPill, xRadius: 7, yRadius: 7)
        trackColor.setFill()
        aiBg.fill()

        let aiPct = CGFloat(min(100, max(0, state.highestAI5hPercent))) / 100.0
        let aiColor = aiSemanticNSColor(percent: state.highestAI5hPercent)
        if aiPct > 0 {
            let fillW = max(12, aiPill.width * aiPct)
            let aiFill = NSBezierPath(
                roundedRect: NSRect(x: aiPill.minX, y: aiPill.minY, width: fillW, height: aiPill.height),
                xRadius: 7,
                yRadius: 7
            )
            aiColor.withAlphaComponent(0.88).setFill()
            aiFill.fill()
        }

        let aiLabel = "AI \(Int(state.highestAI5hPercent.rounded()))%" as NSString
        let aiAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 9.5, weight: .semibold),
            .foregroundColor: fg.withAlphaComponent(0.92),
        ]
        let aiSz = aiLabel.size(withAttributes: aiAttrs)
        aiLabel.draw(at: CGPoint(x: aiPill.midX - aiSz.width / 2, y: aiPill.midY - aiSz.height / 2), withAttributes: aiAttrs)

        // 底部：音量条
        drawVolumeBar(
            in: NSRect(x: rect.minX + 15, y: rect.minY + 14, width: rect.width - 30, height: 5.5),
            state: state,
            fg: fg,
            trackColor: trackColor
        )
    }

    // MARK: 样式 3：电量 + AI 双环高清版

    private static func drawDualRingDock(in rect: NSRect, state: DockRenderState) {
        let fg: NSColor = state.resolvedDark ? .white : NSColor(srgbRed: 0.09, green: 0.11, blue: 0.16, alpha: 1.0)
        let trackColor = fg.withAlphaComponent(state.resolvedDark ? 0.18 : 0.13)
        let center = CGPoint(x: rect.midX, y: rect.midY)

        // 外环：Mac 电量
        let outerR: CGFloat = 35.5
        let outerTrack = NSBezierPath()
        outerTrack.lineWidth = 8.0
        outerTrack.appendArc(withCenter: center, radius: outerR, startAngle: 0, endAngle: 360, clockwise: false)
        trackColor.setStroke()
        outerTrack.stroke()

        let batPct = state.hasBattery ? CGFloat(min(100, max(0, state.batteryPercent))) / 100.0 : 1.0
        if batPct > 0 {
            let outerVal = NSBezierPath()
            outerVal.lineWidth = 8.0
            outerVal.lineCapStyle = .round
            outerVal.appendArc(withCenter: center, radius: outerR, startAngle: 90, endAngle: 90 - 360 * batPct, clockwise: true)
            resolvedBatteryColor(state: state, fg: fg).setStroke()
            outerVal.stroke()
        }

        // 内环：AI 5h 额度
        let innerR: CGFloat = 23.0
        let innerTrack = NSBezierPath()
        innerTrack.lineWidth = 7.2
        innerTrack.appendArc(withCenter: center, radius: innerR, startAngle: 0, endAngle: 360, clockwise: false)
        trackColor.setStroke()
        innerTrack.stroke()

        let aiPct = CGFloat(min(100, max(0, state.highestAI5hPercent))) / 100.0
        if aiPct > 0 {
            let innerVal = NSBezierPath()
            innerVal.lineWidth = 7.2
            innerVal.lineCapStyle = .round
            innerVal.appendArc(withCenter: center, radius: innerR, startAngle: 90, endAngle: 90 - 360 * aiPct, clockwise: true)
            aiSemanticNSColor(percent: state.highestAI5hPercent).setStroke()
            innerVal.stroke()
        }

        // 中心电量读数或常亮标识
        let centerStr = (state.isDisplayAwake ? "☀" : (state.hasBattery ? "\(state.batteryPercent)" : "AC")) as NSString
        let centerAttrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedDigitSystemFont(ofSize: 14, weight: .bold),
            .foregroundColor: state.isDisplayAwake
                ? NSColor(srgbRed: 1.0, green: 0.78, blue: 0.18, alpha: 1.0)
                : fg.withAlphaComponent(0.95),
        ]
        let sz = centerStr.size(withAttributes: centerAttrs)
        centerStr.draw(at: CGPoint(x: center.x - sz.width / 2, y: center.y - sz.height / 2), withAttributes: centerAttrs)
    }

    // MARK: 通用辅助

    private static func drawVolumeBar(in rect: NSRect, state: DockRenderState, fg: NSColor, trackColor: NSColor) {
        let track = NSBezierPath(roundedRect: rect, xRadius: rect.height / 2, yRadius: rect.height / 2)
        trackColor.setFill()
        track.fill()

        let vol = state.audioMuted ? 0 : CGFloat(min(1, max(0, state.audioVolume)))
        if vol > 0 {
            let fillColor: NSColor = state.audioBluetooth
                ? NSColor(srgbRed: 0.22, green: 0.64, blue: 1.0, alpha: 1.0)
                : fg.withAlphaComponent(0.86)
            let fillW = max(rect.height, rect.width * vol)
            let fill = NSBezierPath(
                roundedRect: NSRect(x: rect.minX, y: rect.minY, width: fillW, height: rect.height),
                xRadius: rect.height / 2,
                yRadius: rect.height / 2
            )
            fillColor.setFill()
            fill.fill()
        }
    }

    private static func resolvedBatteryColor(state: DockRenderState, fg: NSColor) -> NSColor {
        if state.batteryState == .discharging {
            let hex = state.colors.dischargingHex.lowercased()
            if hex == "#111111" || hex == "#000000" {
                return NSColor(srgbRed: 0.20, green: 0.84, blue: 0.46, alpha: 1.0)
            }
            return NSColor(hex: state.colors.dischargingHex, fallback: fg)
        }
        return NSColor(hex: state.colors.hex(for: state.batteryState), fallback: fg)
    }

    private static func aiSemanticNSColor(percent: Double) -> NSColor {
        if percent >= 90 { return NSColor(srgbRed: 0.98, green: 0.44, blue: 0.52, alpha: 1.0) }
        if percent >= 70 { return NSColor(srgbRed: 0.98, green: 0.75, blue: 0.14, alpha: 1.0) }
        return NSColor(srgbRed: 0.20, green: 0.83, blue: 0.60, alpha: 1.0)
    }

    private static func statusSymbol(state: DockRenderState, fg: NSColor) -> (String, [NSColor]) {
        if state.isDisplayAwake {
            return ("sun.max.fill", [NSColor(srgbRed: 1.0, green: 0.78, blue: 0.18, alpha: 1.0), fg])
        }
        if state.audioBluetooth {
            let lower = state.activeAudioDeviceName.lowercased()
            let sym = lower.contains("airpods max") ? "airpodsmax" : (lower.contains("airpods") ? "airpodspro" : "headphones")
            return (sym, [NSColor(srgbRed: 0.36, green: 0.72, blue: 1.0, alpha: 1.0), fg])
        }
        if !state.wifiPowered {
            let palette = state.resolvedDark
                ? [NSColor(srgbRed: 1.0, green: 0.68, blue: 0.22, alpha: 1.0), NSColor.white.withAlphaComponent(0.84)]
                : [NSColor(srgbRed: 0.88, green: 0.46, blue: 0.05, alpha: 1.0), NSColor.black.withAlphaComponent(0.65)]
            return ("wifi.slash", palette)
        }
        if state.wifiConnected {
            return ("wifi", [fg, fg])
        }
        return ("wifi", [fg.withAlphaComponent(0.65), fg.withAlphaComponent(0.5)])
    }
}

// MARK: - SwiftUI 预览组件（用于设置页和截图导出）

struct DockIconPreviewView: View {
    let state: DockRenderState
    var size: CGFloat = 64

    var body: some View {
        Image(nsImage: DockIconRenderer.render(state: state))
            .resizable()
            .interpolation(.high)
            .frame(width: size, height: size)
    }
}
