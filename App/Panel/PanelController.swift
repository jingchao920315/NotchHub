import AppKit
import CoreModel
import SwiftUI

// MARK: - 面板标签页路由与非激活工作台 NSPanel 控制器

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

@MainActor
@Observable
final class PanelViewModel {
    var activeTab: PanelTab = .overview
    var isPinned: Bool = false
}

@MainActor
final class PanelController {
    private let store: MetricsStore
    private let viewModel = PanelViewModel()
    private var panel: NSPanel?
    private var globalMonitor: Any?
    private var localMonitor: Any?
    private var lastAnchorView: NSView?

    var onOpenSettings: (() -> Void)?
    var onRequestLocation: (() -> Void)?

    private let panelWidth: CGFloat = 424
    private let panelMaxHeight: CGFloat = 620

    init(store: MetricsStore) {
        self.store = store
    }

    var isVisible: Bool { panel?.isVisible == true }

    func toggle(relativeTo anchorView: NSView?) {
        if isVisible {
            close()
        } else {
            open(relativeTo: anchorView)
        }
    }

    func open(relativeTo anchorView: NSView?) {
        lastAnchorView = anchorView
        let panel = ensurePanel()
        positionPanel(panel, anchorView: anchorView)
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
            contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: panelMaxHeight),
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

        let root = MainPanelView(
            store: store,
            viewModel: viewModel,
            onOpenSettings: { [weak self] in
                self?.close()
                self?.onOpenSettings?()
            },
            onRequestLocation: { [weak self] in
                self?.onRequestLocation?()
            }
        )
        .frame(width: panelWidth)
        .frame(maxHeight: .infinity)
        .background(PanelVisualEffectBackground())
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .strokeBorder(.white.opacity(0.12), lineWidth: 0.75)
        )

        let hosting = NSHostingView(rootView: root)
        hosting.frame = p.contentView?.bounds ?? .zero
        hosting.autoresizingMask = [.width, .height]
        p.contentView = hosting
        self.panel = p
        return p
    }

    private func positionPanel(_ panel: NSPanel, anchorView: NSView?) {
        let screen = anchorView?.window?.screen ?? NSScreen.main
        let visible = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let height: CGFloat = min(panelMaxHeight, visible.height - 16)

        var rightEdge = visible.maxX - 10
        if let anchorView, let win = anchorView.window {
            let rectInScreen = win.convertToScreen(anchorView.convert(anchorView.bounds, to: nil))
            if rectInScreen.width > 0,
               rectInScreen.maxX >= visible.minX,
               rectInScreen.minX <= visible.maxX {
                rightEdge = min(visible.maxX - 8, max(rectInScreen.maxX + 24, visible.minX + panelWidth + 8))
            }
        }

        let x = max(visible.minX + 8, rightEdge - panelWidth)
        let y = visible.maxY - height - 6
        panel.setFrame(NSRect(x: x, y: y, width: panelWidth, height: height), display: true)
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
