import Testing
import Foundation
@testable import SystemKit

@Suite struct FormatTests {
    @Test func rateFormat() {
        #expect(ByteFormat.rateString(881 * 1024) == "881 KB/s")
        #expect(ByteFormat.rateString(2.0 * 1024 * 1024) == "2.0 MB/s")
        #expect(ByteFormat.rateString(0) == "0 B/s")
    }

    @Test func sizeFormat() {
        #expect(ByteFormat.size(12 * 1024 * 1024 * 1024) == "12GB")
        #expect(ByteFormat.size(311 * 1024 * 1024, spaced: true) == "311 MB")
    }

    @Test func pmsetParse() {
        let out = " lowpowermode         1\n powermode            0\n SleepDisabled        0\n"
        let r = PowerMode.parse(out)
        #expect(r.low == true)
        #expect(r.highSupported)
        #expect(r.high == false)
    }

    @Test func bluetoothParse() throws {
        let json = """
        {"SPBluetoothDataType":[{"controller_properties":{},"device_connected":[
          {"AirPods Pro":{"device_address":"AA:BB","device_minorType":"Headphones","device_batteryLevelLeft":"80%","device_batteryLevelRight":"75%","device_batteryLevelCase":"40%"}},
          {"Apple Magic Mouse":{"device_address":"CC:DD","device_minorType":"Mouse","device_batteryLevelMain":"55%"}}],
          "device_not_connected":[{"27\\"键盘":{"device_address":"EE","device_minorType":"Keyboard"}}]}]}
        """
        let devices = BluetoothSampler.parse(Data(json.utf8))
        #expect(devices.count == 3)
        let pods = try #require(devices.first { $0.name == "AirPods Pro" })
        #expect(pods.isAirPods && pods.batteryLeft == 80 && pods.batteryCase == 40 && pods.connected)
        #expect(devices.first { $0.kind == .mouse }?.batteryMain == 55)
        #expect(devices.first { $0.kind == .keyboard }?.connected == false)
    }

    @Test func slidingWindow() {
        var w = SlidingWindow(window: 60)
        w.add(time: 0, values: [1: (0, 0), 2: (0, 0)])
        w.add(time: 10, values: [1: (5_000_000_000, 100), 2: (1_000_000_000, 0)])
        let r = w.rates()
        #expect(abs((r[1]?.cpu ?? 0) - 50) < 0.001)   // 5 秒 CPU / 10 秒 = 50%
        #expect(abs((r[2]?.cpu ?? 0) - 10) < 0.001)
        // 超出窗口的旧样本被淘汰
        w.add(time: 100, values: [1: (6_000_000_000, 100)])
        w.add(time: 110, values: [1: (7_000_000_000, 100)])
        #expect(abs((w.rates()[1]?.cpu ?? 0) - 10) < 0.001)
    }
    @Test func timeFormat() {
        #expect(TimeFormat.compact(2 * 3600 + 13 * 60) == "2h13m")
        #expect(TimeFormat.compact(45 * 60) == "45m")
        #expect(TimeFormat.compact(3 * 86400 + 5 * 3600) == "3d5h")
        #expect(TimeFormat.chinese(4 * 3600 + 51 * 60) == "4 小时 51 分钟")
        #expect(TimeFormat.chinese(7 * 86400 + 12 * 3600 + 49 * 60) == "7 天 12 小时 49 分钟")
    }
}

/// 本机实采探测（只断言范围，并打印数值便于人工核对）
@Suite struct LiveProbe {
    @Test func probe() async throws {
        let cpu = CPUSampler(); _ = cpu.sample()
        let net = NetworkSampler(); _ = net.sample()
        let disk = DiskSampler(); _ = disk.sample()
        let proc = ProcessEnergySampler(); _ = proc.sample()
        try await Task.sleep(for: .seconds(1))
        let c = cpu.sample()
        #expect(c.total >= 0 && c.total <= 1 && c.logicalCores > 0)
        let m = MemorySampler.sample()
        #expect(m.total > 0 && m.used > 0 && m.used <= m.total)
        let d = disk.sample()
        #expect(d.total > 0)
        let g = GPUSampler.sample()
        let s = SensorSampler().sample()
        let b = BatterySampler.sample()
        let n = net.sample()
        let w = ConnectivitySampler.sample()
        let a = AudioController.shared.snapshot()
        let top = proc.sample()
        print("""
        [探测] CPU \(Int(c.total*100))% P\(c.pCoreCount)=\(Int(c.pUsage*100))% E\(c.eCoreCount)=\(Int(c.eUsage*100))%
        [探测] 内存 \(ByteFormat.size(m.used))/\(ByteFormat.size(m.total)) 压力 \(m.pressure)
        [探测] 磁盘 可用 \(ByteFormat.size(d.available))/\(ByteFormat.size(d.total))
        [探测] GPU \(Int(g.device*100))% 渲染 \(Int(g.renderer*100))% 内存 \(ByteFormat.size(g.memoryInUse)) \(g.name)
        [探测] 温度 CPU \(s.cpuTemp.map { String(format: "%.1f", $0) } ?? "—") GPU \(s.gpuTemp.map { String(format: "%.1f", $0) } ?? "—") 传感器数 \(s.all.count)
        [探测] 电池 \(b.percent)% 充电 \(b.isCharging) 插电 \(b.isPluggedIn) 循环 \(b.cycleCount) 健康 \(Int(b.health*100))% \(b.voltage)V \(b.amperage)A \(b.temperature)°C 系统功耗 \(b.systemPower ?? -1)W 剩余 \(b.timeRemaining ?? -1)
        [探测] 网速 ↓\(ByteFormat.rateString(n.downPerSec)) ↑\(ByteFormat.rateString(n.upPerSec))
        [探测] Wi‑Fi 开 \(w.wifiPowered) 连 \(w.wifiConnected) SSID \(w.ssid ?? "nil") RSSI \(w.rssi) 主接口 \(w.primaryInterface ?? "-") VPN \(w.vpnInterface ?? "无")
        [探测] 音频 输出 \(a.output.name) \(Int(a.output.volume*100))% 蓝牙 \(a.output.isBluetooth) 输入 \(a.input.name) \(Int(a.input.volume*100))%
        [探测] 蓝牙 开 \(BluetoothSampler.isPowered)
        [探测] 夜览支持 \(SystemActions.nightShiftSupported) 当前 \(SystemActions.isNightShiftOn) 深色 \(SystemActions.isDarkMode)
        [探测] Top: \(top.prefix(5).map { "\($0.name) \(String(format: "%.1f", $0.cpuPercent))%" }.joined(separator: ", "))
        """)
    }
}
