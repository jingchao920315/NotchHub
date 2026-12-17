import AppKit
import CoreModel
import SwiftUI
import WidgetShared

// MARK: - 桌面小组件 3 步可视化添加引导与扩展注册排障

struct WidgetSetupGuideContent: View {
    let accent: Color
    let onSyncNow: () -> Void

    @State private var copiedKeyword = false
    @State private var isRegistering = false
    @State private var registerFeedback: String?
    @State private var registerSucceeded = true

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "rectangle.3.group.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(accent)
                Text("添加桌面小组件")
                    .font(.system(size: 13.5, weight: .semibold))
            }

            HStack(alignment: .top, spacing: 10) {
                stepOneCard
                stepTwoCard
                stepThreeCard
            }

            troubleshootingBar
        }
    }

    // MARK: - 3 步图文卡片

    private var stepOneCard: some View {
        stepCard(number: "1", title: "打开小组件库", desc: "桌面右键选择「编辑小组件…」。") {
            VStack(alignment: .leading, spacing: 3) {
                menuMockRow("新建文件夹", highlighted: false)
                menuMockRow("编辑小组件…", highlighted: true)
                menuMockRow("显示简介", highlighted: false)
            }
            .padding(6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            HStack(spacing: 5) {
                Button {
                    copySearchKeyword()
                } label: {
                    Label(copiedKeyword ? "已复制" : "复制 NotchHub", systemImage: copiedKeyword ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)

                Button {
                    revealDesktop()
                } label: {
                    Label("露出桌面", systemImage: "macwindow.on.rectangle")
                        .font(.system(size: 10, weight: .medium))
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
        }
    }

    private var stepTwoCard: some View {
        stepCard(number: "2", title: "搜索 NotchHub", desc: "在面板中搜索 NotchHub。") {
            HStack(spacing: 5) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                Text("NotchHub")
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                Spacer()
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 6, style: .continuous))

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 4), GridItem(.flexible(), spacing: 4)], spacing: 4) {
                sizePill("设备电量 2×2")
                sizePill("AI 额度 2×2")
                sizePill("系统性能 2×2")
                sizePill("全能聚合 4×2")
            }
        }
    }

    private var stepThreeCard: some View {
        stepCard(number: "3", title: "拖放到桌面", desc: "拖到桌面任意位置即可。") {
            ZStack {
                HStack(spacing: 6) {
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(accent.opacity(0.18))
                        .frame(width: 44, height: 44)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .strokeBorder(Color.white.opacity(0.75), lineWidth: 1.4)
                        )
                        .overlay(
                            Image(systemName: "sparkles")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(accent)
                        )

                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(Color.primary.opacity(0.07))
                        .frame(width: 44, height: 44)
                        .overlay(
                            Image(systemName: "calendar")
                                .font(.system(size: 12))
                                .foregroundStyle(.secondary)
                        )
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
        }
    }

    private var troubleshootingBar: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Text("列表中找不到 NotchHub？")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)

                Spacer()

                Button {
                    reregisterWidgetExtension()
                } label: {
                    if isRegistering {
                        HStack(spacing: 5) {
                            ProgressView().controlSize(.mini)
                            Text("正在注册…")
                        }
                    } else {
                        Label("刷新小组件列表", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .disabled(isRegistering)
            }

            if let registerFeedback {
                Text(registerFeedback)
                    .font(.system(size: 11))
                    .foregroundStyle(registerSucceeded ? Color.green : Color.orange)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
        )
    }

    private func stepCard<Extra: View>(
        number: String,
        title: String,
        desc: String,
        @ViewBuilder extra: () -> Extra
    ) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Text(number)
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(width: 17, height: 17)
                    .background(accent, in: Circle())
                Text(title)
                    .font(.system(size: 11.5, weight: .semibold))
                    .lineLimit(1)
            }

            extra()

            Text(desc)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
        )
    }

    private func menuMockRow(_ label: String, highlighted: Bool) -> some View {
        Text(label)
            .font(.system(size: 10, weight: highlighted ? .semibold : .regular))
            .foregroundStyle(highlighted ? Color.white : Color.secondary)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(highlighted ? accent : .clear, in: RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    private func sizePill(_ label: String) -> some View {
        Text(label)
            .font(.system(size: 9.5, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 5)
            .padding(.vertical, 3)
            .frame(maxWidth: .infinity)
            .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .lineLimit(1)
    }

    private func copySearchKeyword() {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString("NotchHub", forType: .string)
        copiedKeyword = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            copiedKeyword = false
        }
    }

    private func revealDesktop() {
        for win in NSApp.windows where win.isVisible && win.styleMask.contains(.miniaturizable) {
            win.miniaturize(nil)
        }
    }

    private func reregisterWidgetExtension() {
        guard !isRegistering else { return }
        isRegistering = true
        registerFeedback = nil
        let bundlePath = Bundle.main.bundlePath
        let widgetBundleID = WidgetSnapshotStore.widgetBundleID

        Task.detached(priority: .utility) {
            let lsregister = "/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
            let okLS = Self.runTool(executable: lsregister, arguments: ["-f", bundlePath])
            let okPlugin = Self.runTool(executable: "/usr/bin/pluginkit", arguments: ["-e", "use", "-i", widgetBundleID])

            await MainActor.run {
                onSyncNow()
                isRegistering = false
                if okLS || okPlugin {
                    registerSucceeded = true
                    registerFeedback = "已刷新小组件列表，请在桌面「编辑小组件…」中搜索 NotchHub。"
                } else {
                    registerSucceeded = false
                    registerFeedback = "刷新失败，请确认 NotchHub 已放入「应用程序」文件夹并启动过一次。"
                }
            }
        }
    }

    nonisolated private static func runTool(executable: String, arguments: [String]) -> Bool {
        guard FileManager.default.isExecutableFile(atPath: executable) else { return false }
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: executable)
        proc.arguments = arguments
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        do {
            try proc.run()
            proc.waitUntilExit()
            return proc.terminationStatus == 0
        } catch {
            return false
        }
    }
}

struct WidgetSetupGuideSheet: View {
    let accent: Color
    let onSyncNow: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            WidgetSetupGuideContent(accent: accent, onSyncNow: onSyncNow)

            HStack {
                Spacer()
                Button("完成") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .tint(accent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 680)
    }
}
