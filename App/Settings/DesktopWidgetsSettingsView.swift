import CoreModel
import SwiftUI
import WidgetShared

// MARK: - 官方 WidgetKit 桌面小组件指南、实时画廊与偏好设置

struct DesktopWidgetsSettingsView: View {
    @Bindable var store: MetricsStore
    let lastSyncedAt: Date?
    let onSyncNow: () -> Void
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let accent = ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme).accent
        let snap = store.makeWidgetSnapshot()

        Form {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 10) {
                        Image(systemName: "rectangle.3.group.fill")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundStyle(accent)
                            .frame(width: 34, height: 34)
                            .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 8))

                        VStack(alignment: .leading, spacing: 2) {
                            Text("已接入 macOS 原生 WidgetKit 桌面小组件")
                                .font(.system(size: 13.5, weight: .semibold))
                            Text("支持系统白框落位吸附、自动排斥原生小组件（如日历/电池）、桌面暗色与半透明质感，点击小组件可直达对应工作台标签页。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    Divider()

                    VStack(alignment: .leading, spacing: 6) {
                        Text("添加到桌面的方法（与系统自带小组件完全一致）：")
                            .font(.system(size: 12, weight: .semibold))
                        Text("1. 在桌面空白处 **右键点击** → 选择 **「编辑小组件…」**")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("2. 在左侧列表搜索 **NotchHub**，即可看到下方 4 款小组件")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("3. 拖放到桌面任意位置，即可与苹果日历等原生小组件自动对齐、互相让位")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    HStack {
                        Button("立即同步并刷新系统小组件") {
                            onSyncNow()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(accent)

                        Spacer()

                        if let lastSyncedAt {
                            Text("最近同步：\(lastSyncedAt.formatted(date: .omitted, time: .standard))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
            } header: {
                Text("原生桌面小组件（WidgetKit）")
            }

            Section("显示偏好（实时同步至系统小组件）") {
                Toggle("圆环中心显示百分比 / 费用读数", isOn: $store.config.desktopWidgets.showRingLabels)
                    .onChange(of: store.config.desktopWidgets.showRingLabels) { _, _ in
                        onSyncNow()
                    }
                Text("关闭后将呈现与系统「电池」小组件完全一致的极简纯圆环 + 设备图标视觉。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("可用桌面小组件画廊（4 款官方样式）") {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    galleryCard(
                        kind: .deviceRings,
                        badge: "系统 2×2 小组件",
                        accent: accent
                    ) {
                        NotchDeviceRingsCardView(snapshot: snap)
                            .padding(14)
                            .frame(width: 170, height: 170)
                    }

                    galleryCard(
                        kind: .aiRings,
                        badge: "系统 2×2 小组件",
                        accent: accent
                    ) {
                        NotchAIRingsCardView(snapshot: snap)
                            .padding(14)
                            .frame(width: 170, height: 170)
                    }

                    galleryCard(
                        kind: .systemRings,
                        badge: "系统 2×2 小组件",
                        accent: accent
                    ) {
                        NotchSystemRingsCardView(snapshot: snap)
                            .padding(14)
                            .frame(width: 170, height: 170)
                    }

                    galleryCard(
                        kind: .dashboardMedium,
                        badge: "系统 4×2 中组件",
                        accent: accent
                    ) {
                        NotchDashboardMediumCardView(snapshot: snap)
                            .padding(14)
                            .frame(width: 364, height: 170)
                    }
                }
                .padding(.vertical, 6)
            }
        }
        .formStyle(.grouped)
    }

    private func galleryCard<Content: View>(
        kind: DesktopWidgetKind,
        badge: String,
        accent: Color,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let scale: CGFloat = kind == .dashboardMedium ? 0.54 : 0.72
        let sz = kind.defaultSize

        return VStack(alignment: .leading, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.14, green: 0.08, blue: 0.15),
                                Color(red: 0.08, green: 0.09, blue: 0.14),
                                Color(red: 0.06, green: 0.10, blue: 0.16),
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )

                content()
                    .background(Color(red: 0.10, green: 0.11, blue: 0.14).opacity(0.62))
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 24, style: .continuous)
                            .strokeBorder(.white.opacity(0.22), lineWidth: 0.9)
                    )
                    .environment(\.colorScheme, .dark)
                    .scaleEffect(scale)
                    .frame(width: sz.width * scale, height: sz.height * scale)
                    .shadow(color: .black.opacity(0.45), radius: 10, y: 4)
            }
            .frame(height: 138)
            .frame(maxWidth: .infinity)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(kind.title)
                        .font(.system(size: 13, weight: .semibold))
                    Text(badge)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(accent)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(accent.opacity(0.12), in: Capsule())
                }
                Text(kind.subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.04))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.8)
        )
    }
}
