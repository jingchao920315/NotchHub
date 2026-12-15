import CoreModel
import SwiftUI
import SystemKit

// MARK: - 外观与菜单栏设置（3 选 1 图标画廊 + 5 套强调色主题 + 电池状态配色）

struct AppearanceAndStyleSettingsView: View {
    @Bindable var store: MetricsStore
    var onOpenOnboarding: () -> Void = {}
    @Environment(\.colorScheme) private var colorScheme

    private let batteryItems: [(state: BatterySnapshot.State, title: String)] = [
        (.discharging, "放电"),
        (.charging, "充电中"),
        (.pluggedNotCharging, "已连电源"),
        (.lowPower, "低电量模式"),
        (.highPower, "高电量模式"),
        (.critical, "临界低电量"),
    ]

    var body: some View {
        VStack(spacing: 0) {
            MenuBarPreviewBar(store: store)

            Form {
                Section {
                    Picker("实时图标显示位置", selection: $store.config.iconPlacement) {
                        ForEach(DisplayPlacement.allCases) { place in
                            Text(place.title).tag(place)
                        }
                    }
                    .pickerStyle(.segmented)

                    HStack(spacing: 16) {
                        let dockState = DockIconRenderer.state(from: store, systemIsDark: colorScheme == .dark)
                        DockIconPreviewView(state: dockState, size: 64)
                            .padding(8)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Color.primary.opacity(0.06))
                            )

                        VStack(alignment: .leading, spacing: 10) {
                            Picker("程序坞图标外观", selection: $store.config.dockAppearance) {
                                ForEach(DockAppearanceMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .pickerStyle(.segmented)
                            .disabled(!store.config.iconPlacement.showsInDock)

                            Toggle("程序坞图标显示告警角标（AI ≥ 80% / 低电）", isOn: $store.config.dockShowBadge)
                                .disabled(!store.config.iconPlacement.showsInDock)
                        }
                    }
                    .padding(.vertical, 4)

                    HStack {
                        Text("随时重温菜单栏 / 程序坞图标说明与隐私选项（不会更改现有隐私授权）")
                            .font(.caption)
                            .foregroundStyle(Color.secondary)
                        Spacer()
                        Button("打开新手引导…") {
                            onOpenOnboarding()
                        }
                    }
                } header: {
                    Text("显示位置与程序坞")
                } footer: {
                    Text("选择「仅程序坞」可完全释放刘海屏两侧菜单栏空间；右键程序坞图标即可随时打开工作台或切换常亮。")
                }

                Section("主图标样式（菜单栏与程序坞共用内核）") {
                    Toggle("显示菜单栏主图标", isOn: $store.config.showTrioIcon)
                        .disabled(!store.config.iconPlacement.showsInMenuBar)

                    HStack(spacing: 10) {
                        ForEach(MenuBarStyle.allCases) { style in
                            styleGalleryCard(style)
                        }
                    }
                    .padding(.vertical, 4)

                    if store.config.menuBarStyle == .compact {
                        Toggle("圆弧内显示电量数字", isOn: $store.config.trioShowPercent)
                        LabeledContent("圆弧线宽") {
                            HStack(spacing: 8) {
                                Slider(value: $store.config.trioRingWidth, in: 1.6...3.4, step: 0.2)
                                    .frame(width: 150)
                                Text(String(format: "%.1f pt", store.config.trioRingWidth))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .monospacedDigit()
                                    .frame(width: 44, alignment: .trailing)
                            }
                        }
                    }
                }

                Section("工作台强调色") {
                    HStack(spacing: 14) {
                        ForEach(AccentTheme.allCases) { theme in
                            Button {
                                store.config.accentTheme = theme
                            } label: {
                                VStack(spacing: 5) {
                                    Circle()
                                        .fill(ResolvedPalette(theme: theme, colorScheme: colorScheme).accent)
                                        .frame(width: 24, height: 24)
                                        .overlay(
                                            Circle()
                                                .strokeBorder(.white, lineWidth: store.config.accentTheme == theme ? 2.2 : 0)
                                        )
                                        .shadow(color: .black.opacity(0.15), radius: 2, y: 1)

                                    Text(theme.title)
                                        .font(.system(size: 11, weight: store.config.accentTheme == theme ? .semibold : .regular))
                                        .foregroundStyle(store.config.accentTheme == theme ? .primary : .secondary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section {
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                        ForEach(batteryItems, id: \.state) { item in
                            let hex = store.config.batteryColors.hex(for: item.state)
                            HStack(spacing: 8) {
                                ColorPicker("", selection: Binding(
                                    get: { Color(nsColor: NSColor(hex: hex)) },
                                    set: { c in
                                        if let newHex = c.toHexString() {
                                            store.config.batteryColors.setHex(newHex, for: item.state)
                                        }
                                    }
                                ), supportsOpacity: false)
                                .labelsHidden()

                                Text(item.title)
                                    .font(.system(size: 12))
                                Spacer()
                            }
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    HStack {
                        Text("电池状态颜色")
                        Spacer()
                        Button("恢复默认") {
                            store.config.batteryColors = BatteryColors()
                        }
                        .buttonStyle(.plain)
                        .font(.caption)
                        .foregroundStyle(ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme).accent)
                    }
                }
            }
            .formStyle(.grouped)
            .clipped()
        }
    }

    private func styleGalleryCard(_ style: MenuBarStyle) -> some View {
        let selected = store.config.menuBarStyle == style
        let accent = ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme).accent
        var previewState = MenuBarRenderHelper.trioState(from: store)
        previewState.style = style
        let sz = MenuBarImageRenderer.trioSize(for: style)

        return Button {
            store.config.menuBarStyle = style
        } label: {
            VStack(spacing: 8) {
                HStack(spacing: 6) {
                    TrioPreviewRepresentable(
                        state: previewState,
                        appearance: NSAppearance(named: .darkAqua)
                    )
                    .frame(width: sz.width, height: sz.height)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(white: 0.12), in: RoundedRectangle(cornerRadius: 8))

                Text(style.title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.primary)

                Text(style.subtitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
            }
            .padding(10)
            .frame(maxWidth: .infinity, minHeight: 112)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(selected ? accent.opacity(0.10) : Color.primary.opacity(0.04))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? accent : Color.primary.opacity(0.08), lineWidth: selected ? 1.6 : 0.8)
            )
        }
        .buttonStyle(.plain)
    }
}

private extension Color {
    func toHexString() -> String? {
        guard let rgb = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        let r = Int((rgb.redComponent * 255).rounded())
        let g = Int((rgb.greenComponent * 255).rounded())
        let b = Int((rgb.blueComponent * 255).rounded())
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}
