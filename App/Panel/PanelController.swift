import AppKit
import CoreModel
import SwiftUI

// MARK: - 面板标签页路由、气泡箭头锚点与非激活工作台 NSPanel 控制器

enum PanelTab: Int, CaseIterable, Identifiable {
    case overview = 0
    case performance = 1
    case ai = 2
    case devices = 3

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .overview: "概览"
        case .performance: "性能"
        case .ai: "AI 额度"
        case .devices: "设备"
        }
    }

    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .performance: "cpu"
        case .ai: "sparkles"
        case .devices: "macbook.and.iphone"
        }
    }
}

enum PopoverArrowEdge: Equatable {
    case none
    case top
    case bottom
}

enum PanelAnchor {
    case statusBar(NSView?)
    case dock(NSPoint?)
    case automatic
}

@MainActor
@Observable
final class PanelViewModel {
    var activeTab: PanelTab = .overview
    var isPinned: Bool = false
    var arrowEdge: PopoverArrowEdge = .top
    var arrowOffsetX: CGFloat = 350
}

@MainActor
final class PanelController {
    private let store: MetricsStore
    private let updateManager: UpdateManager
    private let viewModel = PanelViewModel()
    private var panel: NSPanel?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var lastAnchorView: NSView?
    private var lastDockPoint: NSPoint?

    var onOpenSettings: (() -> Void)?
    var onRequestLocation: (() -> Void)?

    private let panelWidth: CGFloat = 424
    private let panelMaxHeight: CGFloat = 620
    private let arrowHeight: CGFloat = 9

    init(store: MetricsStore, updateManager: UpdateManager) {
        self.store = store
        self.updateManager = updateManager
    }

    var isVisible: Bool { panel?.isVisible == true }

    func toggle(anchor: PanelAnchor = .automatic) {
        if isVisible {
            close()
        } else {
            open(tab: nil, anchor: anchor)
        }
    }

    func open(tab: PanelTab? = nil, anchor: PanelAnchor = .automatic) {
        if let tab {
            viewModel.activeTab = tab
        }
        if case .statusBar(let view) = anchor, let view {
            lastAnchorView = view
        }
        let panel = ensurePanel()
        positionPanel(panel, anchor: anchor)
        panel.orderFrontRegardless()
        store.isPanelOpen = true
        installMonitors()
    }

    func close() {
        panel?.orderOut(nil)
        store.isPanelOpen = false
        removeMonitors()
    }

    private func ensurePanel() -> NSPanel {
        if let panel { return panel }
        let p = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: panelMaxHeight + arrowHeight),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        p.level = .statusBar
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = true
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        p.hidesOnDeactivate = false

        let root = PanelBubbleContainerView(
            store: store,
            updateManager: updateManager,
            viewModel: viewModel,
            panelWidth: panelWidth,
            arrowHeight: arrowHeight,
            onOpenSettings: { [weak self] in
                self?.close()
                self?.onOpenSettings?()
            },
            onRequestLocation: { [weak self] in
                self?.onRequestLocation?()
            }
        )

        let hosting = NSHostingView(rootView: root)
        hosting.frame = p.contentView?.bounds ?? .zero
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting
        self.panel = p
        return p
    }

    private func positionPanel(_ panel: NSPanel, anchor: PanelAnchor) {
        let resolved: PanelAnchor = switch anchor {
        case .automatic:
            store.config.iconPlacement.showsInMenuBar
                ? .statusBar(lastAnchorView)
                : .dock(lastDockPoint)
        default:
            anchor
        }

        switch resolved {
        case .statusBar(let view):
            positionNearStatusBar(panel, anchorView: view ?? lastAnchorView)
        case .dock(let clickPoint):
            positionNearDock(panel, clickPoint: clickPoint)
        case .automatic:
            positionNearStatusBar(panel, anchorView: lastAnchorView)
        }
    }

    private func positionNearStatusBar(_ panel: NSPanel, anchorView: NSView?) {
        let screen = anchorView?.window?.screen ?? NSScreen.main ?? NSScreen.screens.first
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let bodyHeight = min(panelMaxHeight, visible.height - 24)
        let totalHeight = bodyHeight + arrowHeight

        var anchorX = visible.maxX - 36
        if let anchorView, let win = anchorView.window {
            let rectInScreen = win.convertToScreen(anchorView.convert(anchorView.bounds, to: nil))
            if rectInScreen.width > 0,
               rectInScreen.maxX >= visible.minX,
               rectInScreen.minX <= visible.maxX {
                anchorX = rectInScreen.midX
            }
        }

        let x = min(max(anchorX - panelWidth / 2, visible.minX + 8), visible.maxX - panelWidth - 8)
        let y = visible.maxY - totalHeight - 2

        viewModel.arrowEdge = .top
        viewModel.arrowOffsetX = min(max(anchorX - x, 28), panelWidth - 28)
        panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: totalHeight), display: true)
    }

    private func dockMetrics(for screen: NSScreen?) -> (orientation: String, thickness: CGFloat) {
        let frame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let visible = screen?.visibleFrame ?? frame
        let dockDefaults = UserDefaults(suiteName: "com.apple.dock")

        let orientation = (dockDefaults?.string(forKey: "orientation") ?? "bottom").lowercased()
        let autoHide = dockDefaults?.bool(forKey: "autohide") ?? false
        let tileSize = CGFloat((dockDefaults?.object(forKey: "tilesize") as? NSNumber)?.doubleValue ?? 48)
        let magnification = dockDefaults?.bool(forKey: "magnification") ?? false
        let largeSize = CGFloat((dockDefaults?.object(forKey: "largesize") as? NSNumber)?.doubleValue ?? Double(tileSize))
        let effectiveTile = magnification ? max(tileSize, min(largeSize, tileSize + 24)) : tileSize

        switch orientation {
        case "left":
            let reserved = max(0, visible.minX - frame.minX)
            let thickness = (!autoHide && reserved >= 24) ? reserved : (effectiveTile + 26)
            return ("left", thickness)
        case "right":
            let reserved = max(0, frame.maxX - visible.maxX)
            let thickness = (!autoHide && reserved >= 24) ? reserved : (effectiveTile + 26)
            return ("right", thickness)
        default:
            let reserved = max(0, visible.minY - frame.minY)
            if !autoHide && reserved >= 24 {
                return ("bottom", reserved + 6)
            }
            // 自动隐藏模式：结合 com.apple.dock 图标尺寸估算并探测当前屏幕上已展开的 Dock 窗口高度
            var thickness = effectiveTile + 36
            if let list = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] {
                for info in list {
                    guard (info[kCGWindowOwnerName as String] as? String) == "Dock",
                          let layer = info[kCGWindowLayer as String] as? Int, layer == 20,
                          let bounds = info[kCGWindowBounds as String] as? [String: Any],
                          let w = (bounds["Width"] as? NSNumber)?.doubleValue,
                          let h = (bounds["Height"] as? NSNumber)?.doubleValue,
                          w > 120, h >= 32, h <= 180 else { continue }
                    thickness = min(140, max(thickness, CGFloat(h) + 10))
                    break
                }
            }
            return ("bottom", thickness)
        }
    }

    private func positionNearDock(_ panel: NSPanel, clickPoint: NSPoint?) {
        let rawPt = clickPoint ?? lastDockPoint ?? NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(rawPt) } ?? NSScreen.main ?? NSScreen.screens.first
        let frame = screen?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let visible = screen?.visibleFrame ?? frame
        let metrics = dockMetrics(for: screen)

        if metrics.orientation == "left" {
            let bodyHeight = min(panelMaxHeight, visible.height - 20)
            let x = frame.minX + metrics.thickness + 8
            let y = min(max(rawPt.y - bodyHeight / 2, visible.minY + 8), visible.maxY - bodyHeight - 8)
            viewModel.arrowEdge = .none
            panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: bodyHeight), display: true)
            return
        }

        if metrics.orientation == "right" {
            let bodyHeight = min(panelMaxHeight, visible.height - 20)
            let x = frame.maxX - metrics.thickness - panelWidth - 8
            let y = min(max(rawPt.y - bodyHeight / 2, visible.minY + 8), visible.maxY - bodyHeight - 8)
            viewModel.arrowEdge = .none
            panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: bodyHeight), display: true)
            return
        }

        // 底部程序坞：兼容常驻与自动隐藏，始终停靠在展开的程序坞及悬停标签正上方
        let anchorX: CGFloat
        if rawPt.y <= frame.minY + max(130, metrics.thickness + 60) {
            lastDockPoint = rawPt
            anchorX = rawPt.x
        } else {
            anchorX = lastDockPoint?.x ?? visible.midX
        }

        let y = frame.minY + metrics.thickness + 6
        let bodyHeight = min(panelMaxHeight, max(360, visible.maxY - y - arrowHeight - 10))
        let totalHeight = bodyHeight + arrowHeight
        let x = min(max(anchorX - panelWidth / 2, visible.minX + 8), visible.maxX - panelWidth - 8)

        viewModel.arrowEdge = .bottom
        viewModel.arrowOffsetX = min(max(anchorX - x, 28), panelWidth - 28)
        panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: totalHeight), display: true)
    }

    private func installMonitors() {
        removeMonitors()
        globalMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, !self.viewModel.isPinned, let panel = self.panel, panel.isVisible else { return }
                let loc = NSEvent.mouseLocation
                if !panel.frame.contains(loc) {
                    self.close()
                }
            }
        }
        localMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53 { // Esc
                self.close()
                return nil
            }
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if flags == .command, let chars = event.charactersIgnoringModifiers {
                switch chars {
                case "1": self.viewModel.activeTab = .overview; return nil
                case "2": self.viewModel.activeTab = .performance; return nil
                case "3": self.viewModel.activeTab = .ai; return nil
                case "4": self.viewModel.activeTab = .devices; return nil
                case "r", "R": self.store.refreshAllNow(); return nil
                case ",":
                    self.close()
                    self.onOpenSettings?()
                    return nil
                default: break
                }
            }
            return event
        }
    }

    private func removeMonitors() {
        if let g = globalMonitor { NSEvent.removeMonitor(g); globalMonitor = nil }
        if let l = localMonitor { NSEvent.removeMonitor(l); localMonitor = nil }
    }
}

// MARK: - 气泡尾巴容器与自适应外形

private struct PanelBubbleContainerView: View {
    @Bindable var store: MetricsStore
    @Bindable var updateManager: UpdateManager
    @Bindable var viewModel: PanelViewModel
    let panelWidth: CGFloat
    let arrowHeight: CGFloat
    let onOpenSettings: () -> Void
    let onRequestLocation: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let palette = ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme)
        let bubble = PopoverBubbleShape(
            cornerRadius: 16,
            arrowEdge: viewModel.arrowEdge,
            arrowOffsetX: viewModel.arrowOffsetX,
            arrowHeight: arrowHeight
        )

        MainPanelView(
            store: store,
            updateManager: updateManager,
            viewModel: viewModel,
            onOpenSettings: onOpenSettings,
            onRequestLocation: onRequestLocation
        )
        .padding(.top, viewModel.arrowEdge == .top ? arrowHeight : 0)
        .padding(.bottom, viewModel.arrowEdge == .bottom ? arrowHeight : 0)
        .frame(width: panelWidth)
        .frame(maxHeight: .infinity)
        .background(
            ZStack {
                PanelVisualEffectBackground()
                palette.canvasTint
            }
        )
        .clipShape(bubble)
        .overlay(
            bubble.strokeBorder(.white.opacity(colorScheme == .dark ? 0.14 : 0.32), lineWidth: 0.8)
        )
    }
}

struct PopoverBubbleShape: InsettableShape {
    var cornerRadius: CGFloat = 16
    var arrowEdge: PopoverArrowEdge
    var arrowOffsetX: CGFloat
    var arrowWidth: CGFloat = 20
    var arrowHeight: CGFloat = 9
    var insetAmount: CGFloat = 0

    func inset(by amount: CGFloat) -> PopoverBubbleShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }

    func path(in rawRect: CGRect) -> Path {
        let rect = rawRect.insetBy(dx: insetAmount, dy: insetAmount)
        guard arrowEdge != .none else {
            return RoundedRectangle(cornerRadius: max(0, cornerRadius - insetAmount), style: .continuous).path(in: rect)
        }

        let r = max(4, cornerRadius - insetAmount)
        let top = rect.minY + (arrowEdge == .top ? arrowHeight : 0)
        let bottom = rect.maxY - (arrowEdge == .bottom ? arrowHeight : 0)
        let left = rect.minX
        let right = rect.maxX

        let halfW = arrowWidth / 2
        let clampedX = min(max(arrowOffsetX, left + r + halfW + 4), right - r - halfW - 4)
        let arrowLeft = clampedX - halfW
        let arrowRight = clampedX + halfW

        var path = Path()
        // 从左上角圆弧终点开始顺时针绘制
        path.move(to: CGPoint(x: left + r, y: top))

        if arrowEdge == .top {
            path.addLine(to: CGPoint(x: arrowLeft, y: top))
            path.addQuadCurve(
                to: CGPoint(x: clampedX - 2.2, y: rect.minY + 1.4),
                control: CGPoint(x: clampedX - 4.2, y: top - 0.5)
            )
            path.addQuadCurve(
                to: CGPoint(x: clampedX + 2.2, y: rect.minY + 1.4),
                control: CGPoint(x: clampedX, y: rect.minY - 0.6)
            )
            path.addQuadCurve(
                to: CGPoint(x: arrowRight, y: top),
                control: CGPoint(x: clampedX + 4.2, y: top - 0.5)
            )
        }

        path.addLine(to: CGPoint(x: right - r, y: top))
        path.addArc(
            center: CGPoint(x: right - r, y: top + r),
            radius: r,
            startAngle: .degrees(-90),
            endAngle: .degrees(0),
            clockwise: false
        )

        path.addLine(to: CGPoint(x: right, y: bottom - r))
        path.addArc(
            center: CGPoint(x: right - r, y: bottom - r),
            radius: r,
            startAngle: .degrees(0),
            endAngle: .degrees(90),
            clockwise: false
        )

        if arrowEdge == .bottom {
            path.addLine(to: CGPoint(x: arrowRight, y: bottom))
            path.addQuadCurve(
                to: CGPoint(x: clampedX + 2.2, y: rect.maxY - 1.4),
                control: CGPoint(x: clampedX + 4.2, y: bottom + 0.5)
            )
            path.addQuadCurve(
                to: CGPoint(x: clampedX - 2.2, y: rect.maxY - 1.4),
                control: CGPoint(x: clampedX, y: rect.maxY + 0.6)
            )
            path.addQuadCurve(
                to: CGPoint(x: arrowLeft, y: bottom),
                control: CGPoint(x: clampedX - 4.2, y: bottom + 0.5)
            )
        }

        path.addLine(to: CGPoint(x: left + r, y: bottom))
        path.addArc(
            center: CGPoint(x: left + r, y: bottom - r),
            radius: r,
            startAngle: .degrees(90),
            endAngle: .degrees(180),
            clockwise: false
        )

        path.addLine(to: CGPoint(x: left, y: top + r))
        path.addArc(
            center: CGPoint(x: left + r, y: top + r),
            radius: r,
            startAngle: .degrees(180),
            endAngle: .degrees(270),
            clockwise: false
        )

        path.closeSubpath()
        return path
    }
}

struct PanelVisualEffectBackground: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = .hudWindow
        v.blendingMode = .behindWindow
        v.state = .active
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
