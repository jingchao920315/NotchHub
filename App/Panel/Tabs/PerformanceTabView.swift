import AppKit
import CoreModel
import SwiftUI
import SystemKit

// MARK: - 标签 2：性能与高占用进程工作台

struct PerformanceTabView: View {
    @Bindable var store: MetricsStore
    let palette: ResolvedPalette
    @State private var hoveredProcessID: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            cpuSection
            gpuSection
            memorySection
            processSection
        }
    }

    private var cpuSection: some View {
        let cores = store.cpu.perCore
        let eCount = min(store.cpu.eCoreCount, cores.count)
        let eSlice = (eCount > 0 && !cores.isEmpty)
            ? Array(cores.prefix(eCount))
            : Array(repeating: store.cpu.eUsage, count: max(1, store.cpu.eCoreCount))
        let pSlice = (eCount < cores.count && !cores.isEmpty)
            ? Array(cores.dropFirst(eCount))
            : Array(repeating: store.cpu.pUsage, count: max(1, store.cpu.pCoreCount))

        return BentoCard(palette: palette, padding: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("CPU 处理器", systemImage: "cpu")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                if let temp = store.sensors.cpuTemp {
                    StatusBadge(text: "\(Int(temp.rounded()))°C", tint: temp >= 85 ? palette.danger : palette.success)
                }
                Text("\(Int((store.cpu.total * 100).rounded()))%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
            }

            HStack(spacing: 10) {
                cpuGaugeCard(
                    badge: "P",
                    title: "性能核 (\(store.cpu.pCoreCount)P)",
                    usage: store.cpu.pUsage,
                    coreValues: pSlice,
                    tint: palette.metricGPU
                )
                cpuGaugeCard(
                    badge: "E",
                    title: "能效核 (\(store.cpu.eCoreCount)E)",
                    usage: store.cpu.eUsage,
                    coreValues: eSlice,
                    tint: palette.success
                )
            }

            HStack(spacing: 14) {
                Text("用户 \(Int((store.cpu.user * 100).rounded()))%")
                Text("系统 \(Int((store.cpu.system * 100).rounded()))%")
                Text("空闲 \(Int((store.cpu.idle * 100).rounded()))%")
                Spacer()
                Text("\(store.cpu.logicalCores) 逻辑核")
            }
            .font(.system(size: 10))
            .foregroundStyle(palette.textMuted)
            .monospacedDigit()
        }
    }

    private func cpuGaugeCard(badge: String, title: String, usage: Double, coreValues: [Double], tint: Color) -> some View {
        HStack(spacing: 10) {
            ArcGaugeView(
                progress: usage,
                tint: tint,
                palette: palette,
                size: 46,
                lineWidth: 4.8,
                centerText: badge,
                centerFontSize: 12.5
            )
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text("\(Int((usage * 100).rounded()))%")
                        .font(.system(size: 15.5, weight: .bold, design: .rounded))
                        .foregroundStyle(palette.textPrimary)
                        .monospacedDigit()
                    Text(title)
                        .font(.system(size: 10))
                        .foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                }
                MiniCoreBarsView(values: coreValues, tint: tint, palette: palette)
            }
        }
        .padding(9)
        .background(palette.controlFill, in: RoundedRectangle(cornerRadius: 10))
    }

    private var gpuSection: some View {
        let memRatio = store.memory.total > 0 ? (store.gpu.memoryInUse / store.memory.total) : 0
        let memArcProgress = store.gpu.memoryInUse > 0 ? max(0.04, memRatio) : 0

        return BentoCard(palette: palette, padding: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label("GPU · \(store.gpu.name)", systemImage: "square.stack.3d.up")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("\(Int((store.gpu.device * 100).rounded()))%")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
            }

            HStack(spacing: 10) {
                gpuGaugeCard(
                    title: "渲染器",
                    value: "\(Int((store.gpu.renderer * 100).rounded()))%",
                    progress: store.gpu.renderer,
                    tint: palette.metricGPU
                )
                gpuGaugeCard(
                    title: "分块器",
                    value: "\(Int((store.gpu.tiler * 100).rounded()))%",
                    progress: store.gpu.tiler,
                    tint: palette.accent
                )
                gpuGaugeCard(
                    title: "共享显存",
                    value: ByteFormat.size(store.gpu.memoryInUse),
                    progress: memArcProgress,
                    tint: palette.metricRAM
                )
            }
        }
    }

    private func gpuGaugeCard(title: String, value: String, progress: Double, tint: Color) -> some View {
        VStack(spacing: 2) {
            ArcGaugeView(
                progress: progress,
                tint: tint,
                palette: palette,
                size: 56,
                lineWidth: 5.2,
                centerText: value,
                centerFontSize: 12
            )
            Text(title)
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(palette.textSecondary)
                .offset(y: -2)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .padding(.horizontal, 6)
        .background(palette.controlFill, in: RoundedRectangle(cornerRadius: 10))
    }

    private var memorySection: some View {
        let total = max(1, store.memory.total)
        let appPct = store.memory.app / total
        let wiredPct = store.memory.wired / total
        let compPct = store.memory.compressed / total

        return BentoCard(palette: palette, padding: 12) {
            HStack {
                Label("内存结构", systemImage: "memorychip")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                Spacer()
                Text("\(ByteFormat.size(store.memory.used)) / \(ByteFormat.size(store.memory.total))")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                    .monospacedDigit()
            }

            GeometryReader { geo in
                HStack(spacing: 1.5) {
                    RoundedRectangle(cornerRadius: 3).fill(palette.metricRAM)
                        .frame(width: max(0, geo.size.width * CGFloat(appPct)))
                    RoundedRectangle(cornerRadius: 3).fill(palette.metricWired)
                        .frame(width: max(0, geo.size.width * CGFloat(wiredPct)))
                    RoundedRectangle(cornerRadius: 3).fill(palette.metricSSD)
                        .frame(width: max(0, geo.size.width * CGFloat(compPct)))
                    Spacer(minLength: 0)
                }
                .background(palette.controlFill, in: Capsule())
            }
            .frame(height: 8)

            HStack(spacing: 12) {
                legendDot("App \(ByteFormat.size(store.memory.app))", color: palette.metricRAM)
                legendDot("联动 \(ByteFormat.size(store.memory.wired))", color: palette.metricWired)
                legendDot("压缩 \(ByteFormat.size(store.memory.compressed))", color: palette.metricSSD)
                Spacer()
                Text("可用 \(ByteFormat.size(store.memory.free))")
                    .font(.system(size: 10))
                    .foregroundStyle(palette.textSecondary)
                    .monospacedDigit()
            }
        }
    }

    private func legendDot(_ text: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(text).font(.system(size: 10)).foregroundStyle(palette.textSecondary).monospacedDigit()
        }
    }

    private var processSection: some View {
        BentoCard(palette: palette, padding: 12) {
            SectionHeaderLabel(title: "高占用应用（60 秒滑动窗口）", symbol: "flame", trailing: "\(store.topProcesses.count) 项", palette: palette)

            if store.topProcesses.isEmpty {
                Text("正在采样应用能耗数据…")
                    .font(.system(size: 11))
                    .foregroundStyle(palette.textSecondary)
                    .padding(.vertical, 6)
            } else {
                ForEach(store.topProcesses) { proc in
                    HStack(spacing: 8) {
                        appIcon(for: proc.path)
                            .resizable()
                            .frame(width: 17, height: 17)

                        Text(proc.name)
                            .font(.system(size: 11.5))
                            .foregroundStyle(palette.textPrimary)
                            .lineLimit(1)

                        Spacer()

                        if hoveredProcessID == proc.id {
                            Button("退出") { store.terminateProcess(proc, force: false) }
                                .buttonStyle(.bordered)
                                .controlSize(.mini)
                            Button("强退") { store.terminateProcess(proc, force: true) }
                                .buttonStyle(.bordered)
                                .tint(palette.danger)
                                .controlSize(.mini)
                        } else {
                            Text(String(format: "%.1f%%", proc.cpuPercent))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(palette.textSecondary)
                                .monospacedDigit()
                        }
                    }
                    .padding(.vertical, 2)
                    .contentShape(Rectangle())
                    .onHover { inside in
                        hoveredProcessID = inside ? proc.id : (hoveredProcessID == proc.id ? nil : hoveredProcessID)
                    }
                }
            }
        }
    }

    private func appIcon(for path: String) -> Image {
        if !path.isEmpty {
            return Image(nsImage: NSWorkspace.shared.icon(forFile: path))
        }
        return Image(systemName: "app.dashed")
    }
}
