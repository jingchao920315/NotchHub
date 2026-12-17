import AppKit
import CoreModel
import SwiftUI
import WidgetShared

// MARK: - 新用户引导与匿名活跃统计授权（行为契约对齐 status-trio，NotchHub Bento 视觉风格）

struct TelemetryOnboardingView: View {
    @Bindable var store: MetricsStore
    let isReopened: Bool
    let onFinish: (Bool) -> Void
    let onCustomize: (Bool) -> Void

    @State private var optIn: Bool
    @State private var showWidgetGuide = false
    @Environment(\.colorScheme) private var colorScheme

    init(
        store: MetricsStore,
        isReopened: Bool = false,
        onFinish: @escaping (Bool) -> Void,
        onCustomize: @escaping (Bool) -> Void
    ) {
        self.store = store
        self.isReopened = isReopened
        self.onFinish = onFinish
        self.onCustomize = onCustomize
        // 默认开启匿名活跃统计；仅当用户显式关闭时保持关闭
        _optIn = State(initialValue: store.config.telemetryConsent != .disabled)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            headerSection
            iconGuideSection
            placementSection
            privacyTelemetrySection
            footerActions
        }
        .padding(20)
        .frame(width: 548)
        .background(colorScheme == .dark ? Color(red: 0.085, green: 0.095, blue: 0.125) : Color(nsColor: .windowBackgroundColor))
        .sheet(isPresented: $showWidgetGuide) {
            WidgetSetupGuideSheet(
                accent: ThemePalette.accent(for: store.config.accentTheme),
                onSyncNow: {
                    WidgetSnapshotStore.writeFromHost(store.makeWidgetSnapshot())
                }
            )
        }
    }

    private var headerSection: some View {
        HStack(spacing: 14) {
            if let appIcon = NSApp.applicationIconImage {
                Image(nsImage: appIcon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 52, height: 52)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                Image(systemName: "bolt.shield.fill")
                    .font(.system(size: 24, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 52, height: 52)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }

            VStack(alignment: .leading, spacing: 3) {
                Text(isReopened ? "认识 NotchHub 与隐私设置" : "欢迎使用 NotchHub")
                    .font(.system(size: 18, weight: .bold))
                Text("为刘海屏 MacBook 打造的原生状态聚合、桌面小组件与 AI 额度工作台")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.secondary)
            }
            Spacer()
        }
    }

    private var iconGuideSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text("快速认识实时图标与工作台")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.secondary)

            HStack(spacing: 10) {
                guideTile(
                    symbol: "battery.75",
                    tint: .green,
                    title: "三合一实时图标",
                    desc: "外环系统电量、中心 Wi‑Fi/耳机状态、底条音量与 AI 指示点"
                )
                guideTile(
                    symbol: "computermouse.fill",
                    tint: Color.accentColor,
                    title: "快捷交互方式",
                    desc: "左键展开工作台 · 右键呼出快捷菜单 · ⌥⌘S 全局切换"
                )
                guideTile(
                    symbol: "rectangle.3.group",
                    tint: .cyan,
                    title: "系统桌面小组件",
                    desc: "桌面右键「编辑小组件…」搜索 NotchHub 添加 4 款原生小组件"
                ) {
                    Button {
                        showWidgetGuide = true
                    } label: {
                        Text("查看 3 步添加引导 →")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(.cyan)
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 2)
                }
            }
        }
        .padding(12)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(cardBorder, lineWidth: 0.7))
    }

    private var placementSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("选择实时图标显示位置", systemImage: "menubar.dock.rectangle")
                    .font(.system(size: 12.5, weight: .semibold))
                Spacer()
                Text("可随时在设置中调整")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.secondary)
            }

            Picker("实时图标显示位置", selection: $store.config.iconPlacement) {
                ForEach(DisplayPlacement.allCases) { place in
                    Text(place.title).tag(place)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()

            Text("选择「仅程序坞」可彻底释放刘海两侧菜单栏空间，程序坞图标同样支持右键菜单与实时重绘。")
                .font(.system(size: 11))
                .foregroundStyle(Color.secondary)
        }
        .padding(12)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(cardBorder, lineWidth: 0.7))
    }

    private var privacyTelemetrySection: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .top, spacing: 10) {
                Image("PrivacyTelemetryIcon")
                    .resizable()
                    .interpolation(.high)
                    .scaledToFill()
                    .frame(width: 34, height: 34)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.6)
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("匿名活跃统计（可选 · 默认开启）")
                        .font(.system(size: 12.5, weight: .semibold))
                    Text("仅在正式构建中每 20 小时至多发送 1 次随机安装 UUID、版本、macOS 版本、架构、语言与图标位置。绝不包含姓名、账号、Wi‑Fi、AI 对话或点击行为；服务端单向假名化且不落盘 IP。")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Spacer(minLength: 8)

                Toggle("", isOn: $optIn)
                    .toggleStyle(.switch)
                    .labelsHidden()
            }

            HStack {
                Link(
                    "查看完整遥测与隐私说明 ↗",
                    destination: URL(string: "https://github.com/jingchao920315/NotchHub/blob/main/docs/privacy-telemetry.md")!
                )
                .font(.system(size: 11))

                Spacer()

                Text("稍后可在「设置 → 监控、告警与通用」随时更改")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.secondary)
            }
        }
        .padding(12)
        .background(cardFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(optIn ? Color.accentColor.opacity(0.35) : cardBorder, lineWidth: optIn ? 1.1 : 0.7)
        )
    }

    private var footerActions: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button("自定义设置…") {
                    onCustomize(optIn)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button(isReopened ? "完成" : "完成并开始使用") {
                    onFinish(optIn)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }

            if !isReopened {
                Text("提示：直接关闭窗口将保持「未决定」状态，下次启动时继续询问；在确认前不会发送任何统计请求。")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.secondary)
            }
        }
    }

    private func guideTile<Footer: View>(
        symbol: String,
        tint: Color,
        title: String,
        desc: String,
        @ViewBuilder footer: () -> Footer = { EmptyView() }
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 26, height: 26)
                .background(tint.opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))

            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(Color.primary)

            Text(desc)
                .font(.system(size: 10.5))
                .foregroundStyle(Color.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
            footer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(9)
        .background(Color.primary.opacity(colorScheme == .dark ? 0.045 : 0.035), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var cardFill: Color {
        Color.primary.opacity(colorScheme == .dark ? 0.04 : 0.03)
    }

    private var cardBorder: Color {
        Color.primary.opacity(colorScheme == .dark ? 0.09 : 0.08)
    }
}
