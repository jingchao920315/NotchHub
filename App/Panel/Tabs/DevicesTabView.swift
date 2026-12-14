import AppKit
import CoreModel
import SwiftUI
import SystemKit

// MARK: - 标签 4：设备、电源健康、网络、蓝牙与音频

struct DevicesTabView: View {
    @Bindable var store: MetricsStore
    let palette: ResolvedPalette
    let onRequestLocation: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if store.battery.hasBattery {
                batteryCard
            }
            networkCard
            bluetoothCard
            audioCard
        }
    }

    private var batteryCard: some View {
        BentoCard(palette: palette, padding: 12) {
            HStack {
                Label("电源与电池健康", systemImage: store.battery.isCharging ? "battery.100percent.bolt" : "battery.75")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                StatusBadge(
                    text: store.battery.isCharging ? "充电中" : (store.battery.isPluggedIn ? "已接电源" : "电池供电"),
                    tint: store.battery.isCharging ? palette.success : palette.accent
                )
                Text("\(store.battery.percent)%")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
            }

            HStack(spacing: 8) {
                powerPill("电池", String(format: "%.2f W", abs(store.battery.batteryPower)))
                powerPill("系统功耗", store.battery.systemPower.map { String(format: "%.2f W", $0) } ?? "—")
                powerPill("健康度", "\(Int((store.battery.health * 100).rounded()))%")
                powerPill("循环", "\(store.battery.cycleCount) 次")
            }

            Divider().opacity(0.28)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                KeyValueRow(key: "电压", value: String(format: "%.2f V", store.battery.voltage), palette: palette)
                KeyValueRow(key: "电流", value: String(format: "%.2f A", store.battery.amperage), palette: palette)
                KeyValueRow(key: "温度", value: String(format: "%.1f °C", store.battery.temperature), palette: palette)
                KeyValueRow(key: "运行", value: TimeFormat.compact(DeviceInfo.uptime), palette: palette)
            }

            HStack {
                Button("系统电源设置") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
                Spacer()
                if let rem = store.battery.timeRemaining {
                    Text("预计 \(TimeFormat.chinese(rem))")
                        .font(.system(size: 10.5))
                        .foregroundStyle(palette.textSecondary)
                }
            }
        }
    }

    private func powerPill(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label).font(.system(size: 9.5)).foregroundStyle(palette.textSecondary)
            Text(value).font(.system(size: 11.5, weight: .semibold)).foregroundStyle(palette.textPrimary).monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(7)
        .background(palette.controlFill, in: RoundedRectangle(cornerRadius: 8))
    }

    private var networkCard: some View {
        BentoCard(palette: palette, padding: 12) {
            HStack {
                Label("网络与安全隧道", systemImage: store.connectivity.wifiPowered ? "wifi" : "wifi.slash")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { store.connectivity.wifiPowered },
                    set: { _ in store.toggleWiFi() }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.connectivity.ssid ?? (store.connectivity.wifiConnected ? "Wi‑Fi 已连接" : (store.connectivity.wifiPowered ? "未连接 Wi‑Fi" : "Wi‑Fi 已关闭")))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                    if store.connectivity.wifiConnected && store.connectivity.ssid == nil {
                        Button("授权读取 Wi‑Fi 名称", action: onRequestLocation)
                            .buttonStyle(.plain)
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.accent)
                    } else if store.connectivity.wifiConnected {
                        Text("RSSI \(store.connectivity.rssi) dBm · \(Int(store.connectivity.txRate)) Mbps")
                            .font(.system(size: 10.5))
                            .foregroundStyle(palette.textSecondary)
                    }
                }
                Spacer()
                if store.connectivity.vpnActive {
                    StatusBadge(text: "TUN \(store.connectivity.vpnInterface ?? "utun")", tint: palette.success)
                }
            }
        }
    }

    private var bluetoothCard: some View {
        BentoCard(palette: palette, padding: 12) {
            HStack {
                Label("蓝牙外设", systemImage: "wave.3.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Button {
                    Task { await store.refreshBluetooth() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11))
                        .foregroundStyle(palette.textSecondary)
                }
                .buttonStyle(.plain)

                Toggle("", isOn: Binding(
                    get: { store.bluetooth.powered },
                    set: { _ in store.toggleBluetooth() }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
            }

            if store.bluetooth.connected.isEmpty {
                Text("当前无已连接的蓝牙设备")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textSecondary)
            } else {
                ForEach(store.bluetooth.connected) { dev in
                    HStack(spacing: 8) {
                        Image(systemName: dev.symbol)
                            .font(.system(size: 12.5))
                            .foregroundStyle(palette.textSecondary)
                            .frame(width: 20)
                        Text(dev.name)
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)
                        Spacer()
                        if dev.batteryLeft != nil || dev.batteryRight != nil {
                            HStack(spacing: 4) {
                                if let l = dev.batteryLeft { StatusBadge(text: "L \(l)%", tint: palette.info) }
                                if let r = dev.batteryRight { StatusBadge(text: "R \(r)%", tint: palette.info) }
                                if let c = dev.batteryCase { StatusBadge(text: "盒 \(c)%", tint: palette.textSecondary) }
                            }
                        } else if let m = dev.batteryMain {
                            StatusBadge(text: "\(m)%", tint: m <= 15 ? palette.danger : palette.textSecondary)
                        }
                    }
                }
            }
        }
    }

    private var audioCard: some View {
        BentoCard(palette: palette, padding: 12) {
            SectionHeaderLabel(title: "音频输入输出", symbol: "speaker.wave.2.fill", palette: palette)

            HStack(spacing: 8) {
                Button { store.toggleOutputMute() } label: {
                    Image(systemName: store.audio.output.muted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                        .foregroundStyle(store.audio.output.isBluetooth ? palette.info : palette.textSecondary)
                        .frame(width: 18)
                }
                .buttonStyle(.plain)
                Text(store.audio.output.name.isEmpty ? "输出" : store.audio.output.name)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .frame(width: 82, alignment: .leading)
                Slider(
                    value: Binding(
                        get: { store.audio.output.muted ? 0 : store.audio.output.volume },
                        set: { store.setOutputVolume($0) }
                    ),
                    in: 0...1
                )
                .controlSize(.small)
                Text("\(Int(((store.audio.output.muted ? 0 : store.audio.output.volume) * 100).rounded()))%")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
                    .frame(width: 32, alignment: .trailing)
            }

            HStack(spacing: 8) {
                Image(systemName: "mic.fill")
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 18)
                Text(store.audio.input.name.isEmpty ? "麦克风" : store.audio.input.name)
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .frame(width: 82, alignment: .leading)
                Slider(
                    value: Binding(
                        get: { store.audio.input.volume },
                        set: { store.setInputVolume($0) }
                    ),
                    in: 0...1
                )
                .controlSize(.small)
                Text("\(Int((store.audio.input.volume * 100).rounded()))%")
                    .font(.system(size: 10.5))
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
                    .frame(width: 32, alignment: .trailing)
            }
        }
    }
}
