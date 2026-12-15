import CoreModel
import SwiftUI

// MARK: - 首次启动隐私与匿名统计可选引导（默认关闭）

struct TelemetryOnboardingView: View {
    @Bindable var store: MetricsStore
    let onFinish: (Bool) -> Void
    let onDefer: () -> Void

    @State private var optIn = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Color.accentColor)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 12, style: .continuous))

                VStack(alignment: .leading, spacing: 3) {
                    Text("欢迎使用 NotchHub")
                        .font(.system(size: 16, weight: .bold))
                    Text("隐私优先 · 是否参与匿名活跃统计完全由你决定")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.secondary)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("如果选择开启，NotchHub 仅在正式版本中每日至多发送 1 次最小匿名心跳，帮助了解整体活跃设备规模、macOS 版本与图标位置偏好。")
                    .font(.system(size: 12))
                    .foregroundStyle(Color.primary)

                VStack(alignment: .leading, spacing: 4) {
                    Label("仅包含随机安装 UUID、版本、系统版本、架构、语言与图标位置", systemImage: "checkmark.shield.fill")
                    Label("绝不采集姓名、邮箱、序列号、Wi‑Fi、AI 额度或任何点击行为", systemImage: "lock.shield.fill")
                    Label("服务端使用 HMAC-SHA256 单向假名化，且不将 IP 写入数据库", systemImage: "server.rack")
                }
                .font(.system(size: 11.5))
                .foregroundStyle(Color.secondary)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.7)
            )

            Toggle(isOn: $optIn) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("开启匿名使用统计（默认关闭）")
                        .font(.system(size: 13, weight: .semibold))
                    Text("随时可在「设置 → 监控、告警与通用 → 隐私与匿名统计」中关闭或恢复。")
                        .font(.system(size: 11))
                        .foregroundStyle(Color.secondary)
                }
            }
            .toggleStyle(.switch)

            HStack {
                Button("稍后决定") {
                    onDefer()
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("完成并开始使用") {
                    onFinish(optIn)
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(22)
        .frame(width: 470)
    }
}
