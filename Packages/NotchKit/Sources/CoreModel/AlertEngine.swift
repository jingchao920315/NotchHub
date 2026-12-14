import Foundation
import SystemKit
import AIUsageKit

// MARK: - 阈值告警引擎（E2）

public struct AlertEvent: Sendable, Equatable, Identifiable {
    public let id: String
    public let title: String
    public let body: String

    public init(id: String, title: String, body: String) {
        self.id = id
        self.title = title
        self.body = body
    }
}

public final class AlertEngine {
    private var lastFired: [String: Date] = [:]
    private var prevFiveHourPercent: [AIProviderID: Double] = [:]
    private let cooldown: TimeInterval

    public init(cooldown: TimeInterval = 15 * 60) {
        self.cooldown = cooldown
    }

    public func evaluate(
        thresholds: AlertThresholds,
        sensors: SensorSnapshot,
        memory: MemorySnapshot,
        disk: DiskSnapshot,
        bluetooth: BluetoothSnapshot,
        aiUsage: AIUsageSnapshot,
        now: Date = Date()
    ) -> [AlertEvent] {
        guard thresholds.enabled else { return [] }
        var events: [AlertEvent] = []

        // 1. CPU 温度告警
        if let temp = sensors.cpuTemp, temp >= thresholds.cpuTempMax {
            emit("cpu_temp", title: "CPU 温度过高",
                 body: "当前 CPU 温度 \(Int(temp.rounded()))°C，已超过阈值 \(Int(thresholds.cpuTempMax))°C。",
                 now: now, into: &events)
        }

        // 2. 内存压力告警
        if thresholds.memoryPressureAlert, memory.pressure == .critical {
            emit("mem_critical", title: "内存压力严重",
                 body: "当前内存占用 \(Int(memory.usage * 100))%（\(ByteFormat.size(memory.used))），建议关闭部分高占用应用。",
                 now: now, into: &events)
        }

        // 3. 磁盘空间不足
        let freeGB = disk.available / (1024 * 1024 * 1024)
        if disk.total > 0, freeGB < thresholds.diskFreeMinGB {
            emit("disk_low", title: "磁盘可用空间不足",
                 body: String(format: "剩余空间 %.1f GB，低于 %.0f GB 告警阈值。", freeGB, thresholds.diskFreeMinGB),
                 now: now, into: &events)
        }

        // 4. 蓝牙外设低电量
        for dev in bluetooth.connected {
            let level = dev.batteryMain ?? min(dev.batteryLeft ?? 100, dev.batteryRight ?? 100)
            if level <= thresholds.bluetoothLowBattery {
                emit("bt_low_\(dev.id)", title: "\(dev.name) 电量低",
                     body: "当前剩余电量 \(level)%，请及时充电。",
                     now: now, into: &events)
            }
        }

        // 5. AI 5h / 周额度告警 & 重置提醒
        for (pid, summary) in aiUsage.providers {
            if let fh = summary.fiveHour {
                let prev = prevFiveHourPercent[pid]
                prevFiveHourPercent[pid] = fh.usedPercent

                if thresholds.aiQuotaResetNotify, let prev, prev >= 20, fh.usedPercent < 5 {
                    emit("ai_reset_\(pid.rawValue)", title: "\(pid.displayName) 5 小时额度已重置",
                         body: "5 小时额度周期已刷新，可继续使用。",
                         now: now, into: &events, ignoreCooldown: true)
                }

                if fh.usedPercent >= thresholds.aiQuotaCriticalPercent {
                    emit("ai_5h_crit_\(pid.rawValue)", title: "\(pid.displayName) 5 小时额度即将耗尽",
                         body: "已使用 \(Int(fh.usedPercent.rounded()))%，请注意控制消耗。",
                         now: now, into: &events)
                } else if fh.usedPercent >= thresholds.aiQuotaWarnPercent {
                    emit("ai_5h_warn_\(pid.rawValue)", title: "\(pid.displayName) 5 小时额度提醒",
                         body: "已使用 \(Int(fh.usedPercent.rounded()))%。",
                         now: now, into: &events)
                }
            }

            if let wk = summary.weekly, wk.usedPercent >= thresholds.aiQuotaCriticalPercent {
                emit("ai_wk_crit_\(pid.rawValue)", title: "\(pid.displayName) 周额度即将耗尽",
                     body: "本周额度已使用 \(Int(wk.usedPercent.rounded()))%。",
                     now: now, into: &events)
            }
        }

        return events
    }

    private func emit(
        _ id: String,
        title: String,
        body: String,
        now: Date,
        into list: inout [AlertEvent],
        ignoreCooldown: Bool = false
    ) {
        if !ignoreCooldown, let last = lastFired[id], now.timeIntervalSince(last) < cooldown {
            return
        }
        lastFired[id] = now
        list.append(AlertEvent(id: id, title: title, body: body))
    }
}
