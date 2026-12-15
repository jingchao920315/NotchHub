import AppKit
import CoreModel
import SwiftUI
import SystemKit

// MARK: - 主工作台容器（Linear / Raycast 分层深浅高级质感 + 4 分段标签）

struct MainPanelView: View {
    @Bindable var store: MetricsStore
    @Bindable var updateManager: UpdateManager
    @Bindable var viewModel: PanelViewModel
    let onOpenSettings: () -> Void
    let onRequestLocation: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var palette: ResolvedPalette {
        ResolvedPalette(theme: store.config.accentTheme, colorScheme: colorScheme)
    }

    var body: some View {
        let p = palette
        VStack(spacing: 0) {
            topHeaderBar(p)
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 8)

            tabSegmentedBar(p)
                .padding(.horizontal, 14)
                .padding(.bottom, 10)

            Divider().opacity(p.isDark ? 0.28 : 0.38)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 10) {
                    if let warning = store.notchWarning, store.config.notchGuardEnabled {
                        notchWarningBanner(warning, palette: p)
                    }

                    if updateManager.hasVisibleUpdateBanner {
                        updateBanner(palette: p)
                    }

                    if let err = store.lastActionError {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundStyle(p.danger)
                                .font(.system(size: 11))
                            Text(err)
                                .font(.system(size: 11))
                                .foregroundStyle(p.danger)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(p.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
                    }

                    tabContent(p)
                }
                .padding(14)
            }

            Divider().opacity(p.isDark ? 0.28 : 0.38)

            bottomStatusBar(p)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
        }
        .background(p.canvasTint)
        .tint(p.accent)
    }

    // MARK: - 顶部工具栏（全部中性统一，零刺眼亮蓝）

    private func topHeaderBar(_ p: ResolvedPalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "bolt.shield.fill")
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(p.textPrimary)
                .frame(width: 24, height: 24)
                .background(p.controlFill, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .strokeBorder(p.cardBorder, lineWidth: 0.75)
                )

            VStack(alignment: .leading, spacing: 0) {
                Text("NotchHub")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(p.textPrimary)
                Text(DeviceInfo.chipName)
                    .font(.system(size: 10))
                    .foregroundStyle(p.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            if store.displayAwake {
                StatusBadge(
                    text: store.displayAwakeExpiresAt.map { "常亮 \(TimeFormat.compact($0.timeIntervalSinceNow))" } ?? "常亮中",
                    tint: p.warning
                )
            }

            headerIconButton(symbol: "arrow.clockwise", palette: p, help: "立即刷新全部指标 (⌘R)") {
                store.refreshAllNow()
            }

            headerIconButton(
                symbol: viewModel.isPinned ? "pin.fill" : "pin",
                palette: p,
                active: viewModel.isPinned,
                help: viewModel.isPinned ? "取消置顶（点击外部自动收起）" : "钉住面板（挂在桌面不自动收起）"
            ) {
                viewModel.isPinned.toggle()
            }

            headerIconButton(symbol: "gearshape", palette: p, help: "打开设置 (⌘,)", action: onOpenSettings)

            Menu {
                Button("立即刷新全部数据", action: store.refreshAllNow)
                Button(updateManager.availableRelease.map { "发现新版本 v\($0.version) · 立即查看" } ?? "检查更新…") {
                    if updateManager.availableRelease != nil {
                        onOpenSettings()
                    } else {
                        updateManager.checkForUpdatesNow(manual: true)
                    }
                }
                Button("打开设置…", action: onOpenSettings)
                Divider()
                Button("退出 NotchHub") { NSApp.terminate(nil) }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(p.textSecondary)
                    .frame(width: 24, height: 24)
                    .background(p.controlFill, in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(p.cardBorder, lineWidth: 0.5))
            }
            .menuStyle(.borderlessButton)
            .menuIndicator(.hidden)
            .tint(p.textSecondary)
            .fixedSize()
        }
    }

    private func headerIconButton(
        symbol: String,
        palette p: ResolvedPalette,
        active: Bool = false,
        help: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(active ? p.accent : p.textSecondary)
                .frame(width: 24, height: 24)
                .background(active ? p.controlActiveFill : p.controlFill, in: RoundedRectangle(cornerRadius: 6))
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(active ? p.controlActiveBorder : p.cardBorder, lineWidth: 0.6)
                )
        }
        .buttonStyle(.plain)
        .help(help)
    }

    // MARK: - 4 分段标签栏

    private func tabSegmentedBar(_ p: ResolvedPalette) -> some View {
        HStack(spacing: 4) {
            ForEach(PanelTab.allCases) { tab in
                let selected = viewModel.activeTab == tab
                Button {
                    withAnimation(.easeOut(duration: 0.14)) {
                        viewModel.activeTab = tab
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: tab.symbol)
                            .font(.system(size: 11, weight: .semibold))
                        Text(tab.title)
                            .font(.system(size: 11.5, weight: selected ? .semibold : .medium))
                    }
                    .foregroundStyle(selected ? p.textPrimary : p.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(selected ? p.cardHoverFill : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(selected ? p.cardBorder : Color.clear, lineWidth: 0.75)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(p.controlFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(p.cardBorder, lineWidth: 0.6)
        )
    }

    @ViewBuilder
    private func tabContent(_ p: ResolvedPalette) -> some View {
        switch viewModel.activeTab {
        case .overview:
            OverviewTabView(
                store: store,
                palette: p,
                onNavigate: { viewModel.activeTab = $0 }
            )
        case .performance:
            PerformanceTabView(store: store, palette: p)
        case .ai:
            AIQuotaTabView(store: store, palette: p)
        case .devices:
            DevicesTabView(store: store, palette: p, onRequestLocation: onRequestLocation)
        }
    }

    // MARK: - 底部常驻迷你状态条

    private func bottomStatusBar(_ p: ResolvedPalette) -> some View {
        HStack(spacing: 10) {
            Button {
                store.toggleOutputMute()
            } label: {
                Image(systemName: store.audio.output.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(store.audio.output.isBluetooth ? p.info : p.textSecondary)
            }
            .buttonStyle(.plain)

            Slider(
                value: Binding(
                    get: { store.audio.output.muted ? 0 : store.audio.output.volume },
                    set: { store.setOutputVolume($0) }
                ),
                in: 0...1
            )
            .controlSize(.mini)
            .frame(width: 96)

            Text("\(Int(((store.audio.output.muted ? 0 : store.audio.output.volume) * 100).rounded()))%")
                .font(.system(size: 10.5))
                .foregroundStyle(p.textSecondary)
                .monospacedDigit()
                .frame(width: 30, alignment: .leading)

            Spacer()

            if store.battery.hasBattery {
                Button {
                    viewModel.activeTab = .devices
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: store.battery.isCharging ? "bolt.fill" : "battery.75")
                            .font(.system(size: 10.5))
                            .foregroundStyle(store.battery.isCharging ? p.success : p.textSecondary)
                        Text("\(store.battery.percent)%")
                            .foregroundStyle(p.textPrimary)
                        if let pw = store.battery.systemPower {
                            Text("· \(String(format: "%.1fW", pw))")
                                .foregroundStyle(p.textSecondary)
                        }
                    }
                    .font(.system(size: 10.5, weight: .medium))
                    .monospacedDigit()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(p.controlFill, in: Capsule())
                    .overlay(Capsule().strokeBorder(p.cardBorder, lineWidth: 0.5))
                }
                .buttonStyle(.plain)
            }

            Text("⌘1-4")
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(p.textMuted)
        }
    }

    private func notchWarningBanner(_ warning: String, palette p: ResolvedPalette) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(p.warning)
                .font(.system(size: 11))
            Text(warning)
                .font(.system(size: 10.5))
                .foregroundStyle(p.textPrimary)
                .lineLimit(2)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(p.warning.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    @ViewBuilder
    private func updateBanner(palette p: ResolvedPalette) -> some View {
        switch updateManager.state {
        case .available(let manifest):
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 8) {
                    Image(systemName: "arrow.down.circle.fill")
                        .foregroundStyle(p.accent)
                        .font(.system(size: 13))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("发现新版本 v\(manifest.version)")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(p.textPrimary)
                        Text(manifest.release_notes.isEmpty ? "已有可用更新，建议立即下载升级。" : manifest.release_notes)
                            .font(.system(size: 10))
                            .foregroundStyle(p.textSecondary)
                            .lineLimit(2)
                    }
                    Spacer(minLength: 4)
                    Button("忽略") {
                        updateManager.skipAvailableVersion()
                    }
                    .buttonStyle(.plain)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.textSecondary)

                    Button("立即升级") {
                        updateManager.downloadAndInstallLatest()
                    }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.mini)
                }
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.accent.opacity(0.13), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(p.accent.opacity(0.32), lineWidth: 0.8)
            )

        case .downloading(let manifest, let progress, let received, let total):
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text("正在下载 v\(manifest.version)…")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(p.textPrimary)
                    Spacer()
                    Text("\(ByteFormat.size(Double(max(0, received)), spaced: true)) / \(ByteFormat.size(Double(max(1, total)), spaced: true)) (\(Int((progress * 100).rounded()))%)")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(p.textSecondary)
                }
                ProgressView(value: progress)
                    .progressViewStyle(.linear)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

        case .verifying(let manifest), .installing(let manifest):
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                Text(updateManager.state == .verifying(manifest) ? "正在校验 SHA256 完整性…" : "正在覆盖安装并重启 v\(manifest.version)…")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(p.textPrimary)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.accent.opacity(0.11), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

        case .completedPrompt(let message):
            HStack(spacing: 6) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(p.success)
                Text(message)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.textPrimary)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.success.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

        case .failed(let message):
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(p.danger)
                    .font(.system(size: 11))
                Text(message)
                    .font(.system(size: 10.5))
                    .foregroundStyle(p.danger)
                    .lineLimit(2)
                Spacer(minLength: 4)
                Button("重试") {
                    updateManager.downloadAndInstallLatest()
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            .padding(9)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(p.danger.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

        default:
            EmptyView()
        }
    }
}
