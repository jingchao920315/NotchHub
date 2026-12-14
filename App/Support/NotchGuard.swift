import AppKit
import CoreGraphics
import CoreModel

// MARK: - 刘海感知与菜单栏防遮挡检测（E1）

@MainActor
enum NotchGuard {
    struct Evaluation {
        let hasNotch: Bool
        let availableRightWidth: CGFloat?
        let usedMenuBarWidth: CGFloat
        let warning: String?
    }

    static func evaluate(screen: NSScreen? = NSScreen.main, enabled: Bool) -> Evaluation {
        guard enabled, let screen else {
            return Evaluation(hasNotch: false, availableRightWidth: nil, usedMenuBarWidth: 0, warning: nil)
        }
        let rightArea = screen.auxiliaryTopRightArea
        let hasNotch = rightArea != nil && (rightArea?.width ?? 0) > 0
        guard hasNotch, let rightWidth = rightArea?.width else {
            return Evaluation(hasNotch: false, availableRightWidth: nil, usedMenuBarWidth: 0, warning: nil)
        }

        // 统计层级 25（kCGStatusWindowLevel）的右上角状态栏窗口占用总宽度
        let opts: CGWindowListOption = [.optionOnScreenOnly, .excludeDesktopElements]
        let list = CGWindowListCopyWindowInfo(opts, kCGNullWindowID) as? [[String: Any]] ?? []
        var usedWidth: CGFloat = 0
        let screenRight = screen.frame.maxX
        let screenLeft = rightArea?.minX ?? screen.frame.midX

        for info in list {
            guard let layer = info[kCGWindowLayer as String] as? Int, layer == 25,
                  let boundsDict = info[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: boundsDict as CFDictionary) else { continue }
            if rect.maxX <= screenRight + 4 && rect.minX >= screenLeft - 120 && rect.width < 600 && rect.height <= 48 {
                usedWidth += rect.width
            }
        }

        let remaining = rightWidth - usedWidth
        let warning: String? = remaining < 12
            ? "刘海右侧空间紧张（剩余约 \(Int(max(0, remaining)))pt），建议减少部分状态栏实例或切换紧凑布局。"
            : nil
        return Evaluation(hasNotch: true, availableRightWidth: Double(rightWidth), usedMenuBarWidth: usedWidth, warning: warning)
    }
}
