import Foundation
import Observation
import SystemKit
import AIUsageKit
import WidgetShared

// MARK: - 后台采样器（将 IOKit / sysctl / shell 采集与主线程隔离）

actor SystemSamplerWorker {
    private let cpuSampler = CPUSampler()
    private let diskSampler = DiskSampler()
    private let netSampler = NetworkSampler()
    private let sensorSampler = SensorSampler()
    private let procSampler = ProcessEnergySampler()

    struct FastPayload: Sendable {
        let cpu: CPUSnapshot
        let memory: MemorySnapshot
        let disk: DiskSnapshot
        let network: NetworkSnapshot
        let gpu: GPUSnapshot
        let sensors: SensorSnapshot
    }

    struct MediumPayload: Sendable {
        let battery: BatterySnapshot
        let connectivity: ConnectivitySnapshot
        let processes: [ProcessUsage]?
        let accessories: [BluetoothDevice]
    }

    func warmUp() {
        _ = cpuSampler.sample()
        _ = diskSampler.sample()
        _ = netSampler.sample()
        _ = procSampler.sample()
    }

    func sampleFast() -> FastPayload {
        FastPayload(
            cpu: cpuSampler.sample(),
            memory: MemorySampler.sample(),
            disk: diskSampler.sample(),
            network: netSampler.sample(),
            gpu: GPUSampler.sample(),
            sensors: sensorSampler.sample()
        )
    }

    func sampleMedium(includeProcesses: Bool = true) -> MediumPayload {
        var bat = BatterySampler.sample()
        let pm = PowerMode.read()
        if let low = pm.low { bat.lowPowerMode = low }
        if let high = pm.high { bat.highPowerMode = high }
        bat.highPowerModeSupported = pm.highSupported
        return MediumPayload(
            battery: bat,
            connectivity: ConnectivitySampler.sample(),
            processes: includeProcesses ? procSampler.sample(limit: 8) : nil,
            accessories: BluetoothSampler.sampleAccessories()
        )
    }

    func sampleBluetooth() -> BluetoothSnapshot {
        BluetoothSampler.sample()
    }
}

// MARK: - 主状态仓库

@MainActor
@Observable
public final class MetricsStore {
    // 实时快照
    public private(set) var cpu = CPUSnapshot()
    public private(set) var memory = MemorySnapshot()
    public private(set) var disk = DiskSnapshot()
    public private(set) var network = NetworkSnapshot()
    public private(set) var gpu = GPUSnapshot()
    public private(set) var sensors = SensorSnapshot()
    public private(set) var battery = BatterySnapshot()
    public private(set) var connectivity = ConnectivitySnapshot()
    public private(set) var bluetooth = BluetoothSnapshot()
    public private(set) var audio = AudioSnapshot()
    public private(set) var topProcesses: [ProcessUsage] = []
    public private(set) var aiUsage = AIUsageSnapshot()

    // 历史趋势（最近 60 个样本）
    public private(set) var cpuHistory: [Double] = []
    public private(set) var gpuHistory: [Double] = []
    public private(set) var powerHistory: [Double] = []

    // 快捷操作状态
    public private(set) var displayAwake = false
    public private(set) var displayAwakeExpiresAt: Date?
    public private(set) var systemAwake = false
    public private(set) var lidNoSleep = false
    public private(set) var darkMode = false
    public private(set) var nightShift = false
    public var lastActionError: String?

    // 刘海检测与提示（E1）
    public var notchWarning: String?
    public var availableMenuBarWidth: Double?

    // 面板打开状态与休眠暂停
    public var isPanelOpen = false {
        didSet {
            guard oldValue != isPanelOpen else { return }
            rescheduleFastTimer()
            if isPanelOpen {
                Task { await refreshMedium() }
            }
        }
    }
    public var isScreenAsleep = false

    // 配置
    public var config: AppConfig {
        didSet {
            scheduleConfigSave()
            if oldValue.sampleIntervalIdle != config.sampleIntervalIdle ||
                oldValue.sampleIntervalActive != config.sampleIntervalActive ||
                oldValue.samplingProfile != config.samplingProfile ||
                oldValue.autoPowerSaveOnBattery != config.autoPowerSaveOnBattery {
                rescheduleFastTimer()
            }
            if oldValue.aiConfig != config.aiConfig {
                refreshAIUsageNow()
            }
        }
    }

    // 告警回调
    public var onAlerts: (([AlertEvent]) -> Void)?

    private let worker = SystemSamplerWorker()
    private let aiMonitor = AIUsageMonitor()
    private let alertEngine = AlertEngine()
    private let displayAssertion = PowerAssertion.display()
    private let systemAssertion = PowerAssertion.system()

    private var fastTimer: DispatchSourceTimer?
    private var saveWorkItem: DispatchWorkItem?
    private var lastMediumRefresh: Date = .distantPast
    private var lastBluetoothRefresh: Date = .distantPast
    private var lastAIRefresh: Date = .distantPast
    private var started = false
    private var isRefreshingBT = false
    private var isRefreshingAI = false

    public var currentSamplingPolicy: EffectiveSamplingPolicy {
        config.effectiveSamplingPolicy(
            onBattery: battery.hasBattery && !battery.isPluggedIn,
            lowPowerMode: battery.lowPowerMode
        )
    }

    public init(config: AppConfig = ConfigStore.load()) {
        self.config = config
    }

    public func start() {
        guard !started else { return }
        started = true

        AudioController.shared.startListening { [weak self] in
            Task { @MainActor [weak self] in
                self?.audio = AudioController.shared.snapshot()
            }
        }
        audio = AudioController.shared.snapshot()
        refreshQuickActionStates()

        Task {
            await worker.warmUp()
            try? await Task.sleep(for: .milliseconds(250))
            await refreshFast()
            await refreshMedium()
            await refreshBluetooth()
            await refreshAIUsage()
        }

        rescheduleFastTimer()
    }

    public func stop() {
        flushConfigSave()
        fastTimer?.cancel()
        fastTimer = nil
        displayAssertion.disable()
        systemAssertion.disable()
        displayAwake = false
        systemAwake = false
        started = false
    }

    public func flushConfigSave() {
        saveWorkItem?.cancel()
        saveWorkItem = nil
        ConfigStore.save(config)
    }

    // MARK: - 定时调度

    private func rescheduleFastTimer() {
        fastTimer?.cancel()
        guard started else { return }
        let policy = currentSamplingPolicy
        let interval = isPanelOpen ? policy.activeInterval : policy.idleInterval
        let timer = DispatchSource.makeTimerSource(queue: .main)
        let leewayMs = Int(max(80, interval * 1000.0 * policy.leewayRatio))
        timer.schedule(deadline: .now() + interval, repeating: interval, leeway: .milliseconds(leewayMs))
        timer.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                await self?.onFastTick()
            }
        }
        timer.resume()
        fastTimer = timer
    }

    private func onFastTick() async {
        guard !isScreenAsleep else { return }
        await refreshFast()

        let now = Date()
        let policy = currentSamplingPolicy
        let mediumTarget = isPanelOpen ? policy.mediumIntervalActive : policy.mediumIntervalIdle
        if now.timeIntervalSince(lastMediumRefresh) >= mediumTarget {
            await refreshMedium()
        }

        if now.timeIntervalSince(lastBluetoothRefresh) >= policy.bluetoothInterval {
            await refreshBluetooth()
        }

        if now.timeIntervalSince(lastAIRefresh) >= policy.aiInterval {
            await refreshAIUsage()
        }
    }

    public func refreshFast() async {
        let p = await worker.sampleFast()
        cpu = p.cpu
        memory = p.memory
        disk = p.disk
        network = p.network
        gpu = p.gpu
        sensors = p.sensors

        appendHistory(&cpuHistory, value: p.cpu.total * 100)
        appendHistory(&gpuHistory, value: p.gpu.device * 100)
        evaluateAlerts()
    }

    public func refreshMedium() async {
        lastMediumRefresh = Date()
        let includeProcesses = isPanelOpen || !currentSamplingPolicy.skipProcessScanWhenIdle
        let p = await worker.sampleMedium(includeProcesses: includeProcesses)
        let wasOnBattery = battery.hasBattery && !battery.isPluggedIn
        let wasLowPower = battery.lowPowerMode

        battery = p.battery
        connectivity = p.connectivity
        if let procs = p.processes {
            topProcesses = procs
        }
        if !p.accessories.isEmpty {
            var snap = bluetooth
            snap.powered = true
            snap.devices = BluetoothSampler.merge(btDevices: snap.devices, accessories: p.accessories)
            bluetooth = snap
        }
        if let pw = p.battery.systemPower {
            appendHistory(&powerHistory, value: pw)
        }
        refreshQuickActionStates()

        let isOnBattery = battery.hasBattery && !battery.isPluggedIn
        let isLowPower = battery.lowPowerMode
        if wasOnBattery != isOnBattery || wasLowPower != isLowPower {
            rescheduleFastTimer()
        }
    }

    public func refreshBluetooth() async {
        guard !isRefreshingBT else { return }
        isRefreshingBT = true
        lastBluetoothRefresh = Date()
        defer { isRefreshingBT = false }
        bluetooth = await Task.detached(priority: .utility) { [worker] in
            await worker.sampleBluetooth()
        }.value
    }

    public func refreshAIUsage() async {
        guard !isRefreshingAI else { return }
        isRefreshingAI = true
        lastAIRefresh = Date()
        defer { isRefreshingAI = false }
        aiUsage = await aiMonitor.refresh(config: config.aiConfig)
        evaluateAlerts()
    }

    public func refreshAIUsageNow() {
        Task { await refreshAIUsage() }
    }

    public func refreshAllNow() {
        Task {
            await refreshFast()
            await refreshMedium()
            await refreshBluetooth()
            await refreshAIUsage()
        }
    }

    private func appendHistory(_ array: inout [Double], value: Double) {
        array.append(value)
        if array.count > 60 { array.removeFirst(array.count - 60) }
    }

    private func evaluateAlerts() {
        let events = alertEngine.evaluate(
            thresholds: config.alerts,
            sensors: sensors,
            memory: memory,
            disk: disk,
            bluetooth: bluetooth,
            aiUsage: aiUsage
        )
        if !events.isEmpty { onAlerts?(events) }
    }

    private func scheduleConfigSave() {
        saveWorkItem?.cancel()
        let snapshot = config
        let work = DispatchWorkItem { ConfigStore.save(snapshot) }
        saveWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15, execute: work)
    }

    // MARK: - 音频与网络交互

    public func setOutputVolume(_ value: Double) {
        AudioController.shared.setVolume(value, input: false)
        audio = AudioController.shared.snapshot()
    }

    public func setInputVolume(_ value: Double) {
        AudioController.shared.setVolume(value, input: true)
        audio = AudioController.shared.snapshot()
    }

    public func toggleOutputMute() {
        AudioController.shared.setMute(!audio.output.muted, input: false)
        audio = AudioController.shared.snapshot()
    }

    public func toggleWiFi() {
        do {
            try ConnectivitySampler.setWiFiPower(!connectivity.wifiPowered)
            Task {
                try? await Task.sleep(for: .milliseconds(300))
                await refreshMedium()
            }
        } catch {
            lastActionError = error.localizedDescription
        }
    }

    public func toggleBluetooth() {
        if !BluetoothSampler.setPower(!bluetooth.powered) {
            lastActionError = "当前系统不支持直接切换蓝牙开关"
        } else {
            Task {
                try? await Task.sleep(for: .milliseconds(500))
                await refreshBluetooth()
            }
        }
    }

    // MARK: - 快捷操作与进程管理

    public func refreshQuickActionStates() {
        displayAwake = displayAssertion.isActive
        displayAwakeExpiresAt = displayAssertion.expiresAt
        systemAwake = systemAssertion.isActive
        lidNoSleep = SystemActions.lidSleepDisabled
        darkMode = SystemActions.isDarkMode
        nightShift = SystemActions.isNightShiftOn
    }

    public func isActionActive(_ id: QuickActionID) -> Bool {
        switch id {
        case .keepDisplayAwake: displayAwake
        case .keepSystemAwake: systemAwake
        case .lidNoSleep: lidNoSleep
        case .lowPowerMode: battery.lowPowerMode
        case .highPowerMode: battery.highPowerMode
        case .darkMode: darkMode
        case .nightShift: nightShift
        case .lockScreen, .screenSaver: false
        }
    }

    public func toggleAction(_ id: QuickActionID, duration: TimeInterval? = nil) {
        lastActionError = nil
        do {
            switch id {
            case .keepDisplayAwake:
                if let duration {
                    displayAssertion.enable(duration: duration) { [weak self] in
                        Task { @MainActor [weak self] in self?.refreshQuickActionStates() }
                    }
                } else if displayAssertion.isActive {
                    displayAssertion.disable()
                } else {
                    displayAssertion.enable()
                }
            case .keepSystemAwake:
                if systemAssertion.isActive { systemAssertion.disable() } else { systemAssertion.enable() }
            case .lidNoSleep:
                try SystemActions.setLidSleepDisabled(!lidNoSleep)
            case .lowPowerMode:
                try SystemActions.setLowPowerMode(!battery.lowPowerMode)
                Task { await refreshMedium() }
            case .highPowerMode:
                guard battery.highPowerModeSupported else { throw ActionError.unsupported }
                try SystemActions.setHighPowerMode(!battery.highPowerMode)
                Task { await refreshMedium() }
            case .darkMode:
                try SystemActions.setDarkMode(!darkMode)
            case .nightShift:
                try SystemActions.setNightShift(!nightShift)
            case .lockScreen:
                try SystemActions.lockScreen()
            case .screenSaver:
                SystemActions.startScreenSaver()
            }
            refreshQuickActionStates()
        } catch {
            lastActionError = error.localizedDescription
        }
    }

    public func terminateProcess(_ proc: ProcessUsage, force: Bool) {
        ProcessEnergySampler.terminate(pids: proc.pids, force: force)
        Task {
            try? await Task.sleep(for: .milliseconds(400))
            await refreshMedium()
        }
    }

    // MARK: - Token 文本格式化（供菜单栏实例与设置预览复用）

    public func formatToken(_ token: MetricToken) -> String {
        switch token {
        case .cpuUsage: "\(Int((cpu.total * 100).rounded()))%"
        case .cpuTemp: sensors.cpuTemp.map { "\(Int($0.rounded()))°" } ?? "—"
        case .gpuUsage: "\(Int((gpu.device * 100).rounded()))%"
        case .gpuTemp: sensors.gpuTemp.map { "\(Int($0.rounded()))°" } ?? "—"
        case .memUsage: "\(Int((memory.usage * 100).rounded()))%"
        case .memUsed: ByteFormat.size(memory.used)
        case .memFree: ByteFormat.size(memory.free)
        case .diskUsage: "\(Int((disk.usage * 100).rounded()))%"
        case .diskRead: ByteFormat.rateString(disk.readPerSec)
        case .diskWrite: ByteFormat.rateString(disk.writePerSec)
        case .netDown: ByteFormat.rateString(network.downPerSec)
        case .netUp: ByteFormat.rateString(network.upPerSec)
        case .batteryPercent: battery.hasBattery ? "\(battery.percent)%" : "AC"
        case .batteryPower: String(format: "%.1fW", abs(battery.batteryPower))
        case .systemPower: battery.systemPower.map { String(format: "%.1fW", $0) } ?? "—"
        case .claude5h:
            aiUsage.claudeSummary?.fiveHour.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .claudeWeek:
            aiUsage.claudeSummary?.weekly.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .claudeReset:
            aiUsage.claudeSummary?.fiveHour?.resetsAt.map { TimeFormat.compact($0.timeIntervalSinceNow) } ?? "—"
        case .codex5h:
            aiUsage.codexSummary?.fiveHour.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .codexWeek:
            aiUsage.codexSummary?.weekly.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .codexReset:
            aiUsage.codexSummary?.fiveHour?.resetsAt.map { TimeFormat.compact($0.timeIntervalSinceNow) } ?? "—"
        case .antigravity5h:
            aiUsage.antigravitySummary?.fiveHour.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .antigravityWeek:
            aiUsage.antigravitySummary?.weekly.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
        case .antigravityReset:
            aiUsage.antigravitySummary?.fiveHour?.resetsAt.map { TimeFormat.compact($0.timeIntervalSinceNow) } ?? "—"
        case .openClaw5h: formatted5hPercent(for: .openClaw)
        case .qwen5h: formatted5hPercent(for: .qwenCode)
        case .kimi5h: formatted5hPercent(for: .kimiCode)
        case .trae5h: formatted5hPercent(for: .trae)
        case .codeBuddy5h: formatted5hPercent(for: .codeBuddy)
        case .qoder5h: formatted5hPercent(for: .qoder)
        case .openCode5h: formatted5hPercent(for: .openCode)
        case .aiTodayTokens:
            TokenFormat.compact(aiUsage.todayTokens)
        case .aiTodayCost:
            TokenFormat.usd(aiUsage.todayCostUSD)
        }
    }

    private func formatted5hPercent(for provider: AIProviderID) -> String {
        aiUsage.providers[provider]?.fiveHour.map { "\(Int($0.usedPercent.rounded()))%" } ?? "—"
    }

    // MARK: - 隐私脱敏演示数据（用于截图导出）

    public func loadDemoData() {
        var demoConfig = AppConfig()
        demoConfig.accentTheme = .indigo
        demoConfig.menuBarStyle = .compact
        self.config = demoConfig

        var c = CPUSnapshot()
        c.total = 0.24; c.user = 0.16; c.system = 0.08; c.idle = 0.76
        c.pCoreCount = 10; c.eCoreCount = 4; c.logicalCores = 14
        c.pUsage = 0.18; c.eUsage = 0.42
        cpu = c

        var g = GPUSnapshot()
        g.device = 0.32; g.renderer = 0.32; g.tiler = 0.14
        g.memoryInUse = 2.4 * 1024 * 1024 * 1024
        g.name = "Apple M4 Pro"
        gpu = g

        var m = MemorySnapshot()
        m.total = 48.0 * 1024 * 1024 * 1024
        m.app = 18.0 * 1024 * 1024 * 1024
        m.wired = 5.2 * 1024 * 1024 * 1024
        m.compressed = 2.8 * 1024 * 1024 * 1024
        m.used = m.app + m.wired + m.compressed
        m.free = m.total - m.used
        m.pressure = .normal
        memory = m

        var d = DiskSnapshot()
        d.total = 926.0 * 1024 * 1024 * 1024
        d.available = 412.0 * 1024 * 1024 * 1024
        d.readPerSec = 42.0 * 1024 * 1024
        d.writePerSec = 18.0 * 1024 * 1024
        disk = d

        var n = NetworkSnapshot()
        n.downPerSec = 3.4 * 1024 * 1024
        n.upPerSec = 420.0 * 1024
        network = n

        var s = SensorSnapshot()
        s.cpuTemp = 43.0; s.gpuTemp = 43.0; s.batteryTemp = 30.4
        sensors = s

        var b = BatterySnapshot()
        b.hasBattery = true; b.percent = 84; b.isPluggedIn = true; b.isCharging = false
        b.cycleCount = 26; b.health = 0.96; b.voltage = 12.24; b.amperage = 0.0
        b.temperature = 30.4; b.batteryPower = 0; b.systemPower = 16.8
        b.highPowerModeSupported = true
        battery = b

        var w = ConnectivitySnapshot()
        w.wifiPowered = true; w.wifiConnected = true; w.ssid = "Studio-5G"
        w.rssi = -54; w.txRate = 1200; w.vpnActive = true; w.vpnInterface = "utun4"
        connectivity = w

        var bt = BluetoothSnapshot()
        bt.powered = true
        bt.devices = [
            BluetoothDevice(name: "AirPods Pro", address: "demo-1", kind: .headphones, connected: true, batteryLeft: 92, batteryRight: 88, batteryCase: 64),
            BluetoothDevice(name: "Magic Keyboard", address: "demo-2", kind: .keyboard, connected: true, batteryMain: 78),
        ]
        bluetooth = bt

        var aud = AudioSnapshot()
        var out = AudioDeviceInfo()
        out.id = 1; out.name = "AirPods Pro"; out.volume = 0.56; out.isBluetooth = true
        var inp = AudioDeviceInfo()
        inp.id = 2; inp.name = "MacBook Pro 麦克风"; inp.volume = 0.68; inp.isBuiltIn = true
        aud.output = out
        aud.input = inp
        audio = aud

        topProcesses = [
            ProcessUsage(pid: 101, name: "Xcode", path: "/Applications/Xcode.app", cpuPercent: 42.6, energyScore: 60),
            ProcessUsage(pid: 102, name: "Antigravity", cpuPercent: 28.4, energyScore: 40),
            ProcessUsage(pid: 103, name: "Safari", path: "/Applications/Safari.app", cpuPercent: 14.2, energyScore: 22),
            ProcessUsage(pid: 104, name: "WindowServer", cpuPercent: 9.8, energyScore: 15),
            ProcessUsage(pid: 105, name: "Terminal", path: "/System/Applications/Utilities/Terminal.app", cpuPercent: 3.1, energyScore: 8),
        ]

        cpuHistory = [18, 22, 19, 25, 31, 28, 24, 21, 26, 29, 34, 27, 23, 20, 22, 25, 28, 24, 21, 24, 27, 25, 23, 24]
        gpuHistory = [22, 24, 28, 30, 35, 33, 29, 27, 31, 34, 38, 36, 32, 30, 29, 33, 35, 32, 30, 31, 34, 33, 31, 32]

        darkMode = true
        displayAwake = true
        displayAwakeExpiresAt = Date().addingTimeInterval(45 * 60)

        let now = Date()
        let cal = Calendar.current
        let baseHour = cal.date(from: cal.dateComponents([.year, .month, .day, .hour], from: now)) ?? now
        let hourlySamples = [120_000, 340_000, 820_000, 1_450_000, 2_100_000, 650_000, 180_000, 90_000,
                             420_000, 1_850_000, 3_200_000, 4_100_000, 2_900_000, 3_600_000, 4_850_000,
                             5_200_000, 3_400_000, 2_750_000, 4_300_000, 5_900_000, 4_600_000, 3_100_000, 4_950_000, 3_850_000]
        let buckets = (0..<24).map { idx in
            let h = baseHour.addingTimeInterval(TimeInterval(-(23 - idx) * 3600))
            let tok = hourlySamples[idx]
            return HourlyBucket(hourStart: h, tokens: tok, costUSD: Double(tok) / 1_000_000 * 0.28)
        }

        let agy = ProviderUsageSummary(
            provider: .antigravity,
            installed: true,
            planLabel: "Pro",
            fiveHour: QuotaWindow(kind: .fiveHour, usedPercent: 62, resetsAt: now.addingTimeInterval(2 * 3600 + 18 * 60), source: .estimated),
            weekly: QuotaWindow(kind: .weekly, usedPercent: 24, resetsAt: nil, source: .estimated),
            todayTokens: 48_200_000,
            weekTokens: 168_400_000,
            monthTokens: 420_000_000,
            todayCostUSD: 12.4,
            weekCostUSD: 44.8,
            monthCostUSD: 112.0,
            burnRateTokensPerMin: 185_000,
            estimatedExhaustion: 74 * 60,
            byModel: [
                ModelBreakdown(model: "gemini-4-hydrogen-high", tokens: 86_400_000, costUSD: 21.6),
                ModelBreakdown(model: "gemini-4-neon-high", tokens: 52_000_000, costUSD: 15.2),
                ModelBreakdown(model: "claude-opus-5-5-medium", tokens: 30_000_000, costUSD: 8.0),
            ],
            byProject: [
                ProjectBreakdown(project: "NotchHub", tokens: 92_400_000, costUSD: 24.5),
                ProjectBreakdown(project: "swift-server", tokens: 48_000_000, costUSD: 12.8),
                ProjectBreakdown(project: "web-studio", tokens: 28_000_000, costUSD: 7.5),
            ],
            hourly24: buckets
        )

        let codex = ProviderUsageSummary(
            provider: .codex,
            installed: true,
            planLabel: "team",
            fiveHour: QuotaWindow(kind: .fiveHour, usedPercent: 31, resetsAt: now.addingTimeInterval(3 * 3600 + 42 * 60), source: .official),
            weekly: QuotaWindow(kind: .weekly, usedPercent: 9, resetsAt: now.addingTimeInterval(5 * 86400), source: .official),
            todayTokens: 11_600_000,
            weekTokens: 42_300_000,
            monthTokens: 128_000_000,
            todayCostUSD: 4.8,
            weekCostUSD: 17.5,
            monthCostUSD: 52.0,
            burnRateTokensPerMin: 64_000,
            byModel: [ModelBreakdown(model: "gpt-6.2-sol", tokens: 42_300_000, costUSD: 17.5)],
            byProject: [ProjectBreakdown(project: "NotchHub", tokens: 28_500_000, costUSD: 11.8)],
            hourly24: buckets.map { HourlyBucket(hourStart: $0.hourStart, tokens: $0.tokens / 4, costUSD: $0.costUSD / 4) }
        )

        let claude = ProviderUsageSummary(
            provider: .claudeCode,
            installed: true,
            planLabel: "Max 5x",
            fiveHour: QuotaWindow(kind: .fiveHour, usedPercent: 18, resetsAt: now.addingTimeInterval(4 * 3600 + 5 * 60), source: .estimated),
            weekly: QuotaWindow(kind: .weekly, usedPercent: 7, resetsAt: nil, source: .estimated),
            todayTokens: 6_400_000,
            weekTokens: 21_500_000,
            monthTokens: 68_000_000,
            todayCostUSD: 5.2,
            weekCostUSD: 18.4,
            monthCostUSD: 56.0,
            burnRateTokensPerMin: 32_000,
            byModel: [ModelBreakdown(model: "claude-opus-5-5", tokens: 21_500_000, costUSD: 18.4)],
            byProject: [ProjectBreakdown(project: "swift-server", tokens: 21_500_000, costUSD: 18.4)],
            hourly24: buckets.map { HourlyBucket(hourStart: $0.hourStart, tokens: $0.tokens / 6, costUSD: $0.costUSD / 6) }
        )

        aiUsage = AIUsageSnapshot(providers: [
            .antigravity: agy,
            .codex: codex,
            .claudeCode: claude,
        ])
    }

    // MARK: - 生成供官方 WidgetKit 小组件消费的轻量快照

    public func makeWidgetSnapshot() -> WidgetSnapshot {
        var btList: [WidgetBluetoothDevice] = []
        for dev in bluetooth.devices where dev.connected {
            let warn = dev.lowWarnLevel ?? 20
            if dev.isAirPods, (dev.batteryLeft != nil || dev.batteryRight != nil) {
                let budsPct = [dev.batteryLeft, dev.batteryRight].compactMap { $0 }.min() ?? 0
                btList.append(WidgetBluetoothDevice(
                    id: "\(dev.id)-buds",
                    name: dev.name,
                    symbol: dev.symbol,
                    batteryPercent: budsPct,
                    isCharging: dev.isCharging,
                    lowWarnLevel: warn
                ))
                if let casePct = dev.batteryCase {
                    let caseSym = dev.name.localizedCaseInsensitiveContains("pro")
                        ? "airpodspro.chargingcase.wireless.fill"
                        : "airpods.chargingcase.wireless.fill"
                    btList.append(WidgetBluetoothDevice(
                        id: "\(dev.id)-case",
                        name: "\(dev.name) 充电盒",
                        symbol: caseSym,
                        batteryPercent: casePct,
                        isCharging: dev.isCharging,
                        lowWarnLevel: warn
                    ))
                }
            } else if let pct = dev.batteryMain
                ?? [dev.batteryLeft, dev.batteryRight].compactMap({ $0 }).min()
                ?? dev.batteryCase {
                btList.append(WidgetBluetoothDevice(
                    id: dev.id,
                    name: dev.name,
                    symbol: dev.symbol,
                    batteryPercent: pct,
                    isCharging: dev.isCharging,
                    lowWarnLevel: warn
                ))
            }
            if btList.count >= 4 { break }
        }
        btList = Array(btList.prefix(4))

        func providerCard(_ id: AIProviderID, defaultName: String, symbol: String) -> WidgetAIProvider {
            let s = aiUsage.providers[id]
            return WidgetAIProvider(
                name: defaultName,
                symbol: symbol,
                installed: s?.installed == true,
                fiveHourPercent: s?.fiveHour?.usedPercent ?? 0,
                weeklyPercent: s?.weekly?.usedPercent
            )
        }

        var dynamicProviders: [WidgetAIProvider] = aiUsage.orderedProviders
            .filter { config.isProviderEnabled($0.provider) && $0.installed }
            .prefix(3)
            .map {
                WidgetAIProvider(
                    name: $0.provider.compactName,
                    symbol: $0.provider.symbol,
                    installed: true,
                    fiveHourPercent: $0.fiveHour?.usedPercent ?? 0,
                    weeklyPercent: $0.weekly?.usedPercent
                )
            }
        if dynamicProviders.count < 3 {
            let existingNames = Set(dynamicProviders.map(\.name))
            for id in AIProviderID.allCases where config.isProviderEnabled(id) {
                if !existingNames.contains(id.compactName) {
                    dynamicProviders.append(providerCard(id, defaultName: id.compactName, symbol: id.symbol))
                    if dynamicProviders.count >= 3 { break }
                }
            }
        }

        let wifiDesc = connectivity.wifiConnected
            ? (connectivity.ssid ?? "Wi‑Fi")
            : (connectivity.wifiPowered ? "未连接 Wi‑Fi" : "Wi‑Fi 已关闭")

        return WidgetSnapshot(
            updatedAt: Date(),
            accentHex: config.accentTheme.hex ?? "#818CF8",
            showRingLabels: config.desktopWidgets.showRingLabels,
            hasBattery: battery.hasBattery,
            batteryPercent: battery.percent,
            isCharging: battery.isCharging,
            bluetoothDevices: btList,
            cpuPercent: cpu.total * 100,
            gpuPercent: gpu.device * 100,
            memoryPercent: memory.usage * 100,
            memoryUsedText: ByteFormat.size(memory.used),
            diskPercent: disk.usage * 100,
            cpuTemp: sensors.cpuTemp,
            netDownText: ByteFormat.rateString(network.downPerSec),
            wifiLabel: wifiDesc,
            displayAwake: displayAwake,
            todayTokensText: TokenFormat.compact(aiUsage.todayTokens),
            todayCostUSD: aiUsage.todayCostUSD,
            todayCostText: TokenFormat.usd(aiUsage.todayCostUSD),
            peakWeeklyPercent: aiUsage.providers.values.compactMap { $0.weekly?.usedPercent }.max() ?? 0,
            antigravity: providerCard(.antigravity, defaultName: "Antigravity", symbol: "atom"),
            codex: providerCard(.codex, defaultName: "Codex", symbol: "terminal.fill"),
            claude: providerCard(.claudeCode, defaultName: "Claude", symbol: "sparkles"),
            providers: dynamicProviders
        )
    }
}
