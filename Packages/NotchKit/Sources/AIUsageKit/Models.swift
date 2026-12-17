import Foundation

// MARK: - AI 用量基础模型

public enum AIProviderID: String, Codable, CaseIterable, Sendable, Identifiable {
    case antigravity
    case claudeCode
    case codex
    case openClaw
    case qwenCode
    case kimiCode
    case trae
    case codeBuddy
    case qoder
    case openCode

    public var id: String { rawValue }

    public var isDomestic: Bool {
        switch self {
        case .antigravity, .claudeCode, .codex: false
        case .openClaw, .qwenCode, .kimiCode, .trae, .codeBuddy, .qoder, .openCode: true
        }
    }

    public var displayName: String {
        switch self {
        case .antigravity: "Antigravity"
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .openClaw: "OpenClaw / 智谱"
        case .qwenCode: "Qwen Code"
        case .kimiCode: "Kimi Code"
        case .trae: "Trae / MarsCode"
        case .codeBuddy: "CodeBuddy"
        case .qoder: "Qoder"
        case .openCode: "OpenCode"
        }
    }

    public var compactName: String {
        switch self {
        case .antigravity: "AGY"
        case .claudeCode: "Claude"
        case .codex: "Codex"
        case .openClaw: "OpenClaw"
        case .qwenCode: "Qwen"
        case .kimiCode: "Kimi"
        case .trae: "Trae"
        case .codeBuddy: "CodeBuddy"
        case .qoder: "Qoder"
        case .openCode: "OpenCode"
        }
    }

    public var shortTag: String {
        switch self {
        case .antigravity: "A"
        case .claudeCode: "C"
        case .codex: "X"
        case .openClaw: "OC"
        case .qwenCode: "Q"
        case .kimiCode: "K"
        case .trae: "T"
        case .codeBuddy: "CB"
        case .qoder: "QD"
        case .openCode: "OP"
        }
    }

    public var symbol: String {
        switch self {
        case .antigravity: "atom"
        case .claudeCode: "sparkles"
        case .codex: "terminal"
        case .openClaw: "pawprint.fill"
        case .qwenCode: "cpu"
        case .kimiCode: "moon.stars.fill"
        case .trae: "bolt.horizontal.circle"
        case .codeBuddy: "bubble.left.and.text.bubble.right"
        case .qoder: "chevron.left.forwardslash.chevron.right"
        case .openCode: "command.square"
        }
    }

    public var defaultPathHint: String {
        switch self {
        case .antigravity: "~/.gemini/antigravity/brain/*/.system_generated/logs/transcript.jsonl"
        case .claudeCode: "~/.claude/projects/**/*.jsonl"
        case .codex: "~/.codex/sessions/**/*.jsonl"
        case .openClaw: "~/.openclaw/agents & ~/.openclaw-autoclaw/agents"
        case .qwenCode: "~/.qwen/{projects,sessions,tmp}"
        case .kimiCode: "~/.kimi-code/sessions & ~/.kimi/sessions"
        case .trae: "~/.trae/sessions & ~/.marscode/{ai-chat,chat}"
        case .codeBuddy: "~/.codebuddy/logs & Application Support/CodeBuddyExtension/Data"
        case .qoder: "~/.qoder & Application Support/Qoder/User/globalStorage"
        case .openCode: "~/.local/share/opencode/storage/message"
        }
    }
}

public enum AntigravityPlan: String, Codable, CaseIterable, Sendable, Identifiable {
    case free
    case pro
    case ultra
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .free: "Free"
        case .pro: "Pro"
        case .ultra: "Ultra"
        case .custom: "自定义"
        }
    }

    /// 5 小时窗口估算加权 token 上限
    public func fiveHourLimit(custom: Int) -> Int {
        switch self {
        case .free: 5_000_000
        case .pro: 20_000_000
        case .ultra: 100_000_000
        case .custom: Swift.max(100_000, custom)
        }
    }

    /// 周窗口估算加权 token 上限
    public func weeklyLimit(custom: Int) -> Int {
        fiveHourLimit(custom: custom) * 10
    }
}

public enum ClaudePlan: String, Codable, CaseIterable, Sendable, Identifiable {
    case pro
    case max5x
    case max20x
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .pro: "Pro"
        case .max5x: "Max 5x"
        case .max20x: "Max 20x"
        case .custom: "自定义"
        }
    }

    /// 5 小时窗口估算加权 token 上限
    public func fiveHourLimit(custom: Int) -> Int {
        switch self {
        case .pro: 7_000_000
        case .max5x: 35_000_000
        case .max20x: 140_000_000
        case .custom: Swift.max(100_000, custom)
        }
    }

    /// 周窗口估算加权 token 上限
    public func weeklyLimit(custom: Int) -> Int {
        fiveHourLimit(custom: custom) * 10
    }
}

public enum DomesticAgentPlan: String, Codable, CaseIterable, Sendable, Identifiable {
    case standard
    case pro
    case max
    case custom

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .standard: "标准版 (10M/5h)"
        case .pro: "专业版 (30M/5h)"
        case .max: "旗舰版 (100M/5h)"
        case .custom: "自定义"
        }
    }

    public func fiveHourLimit(custom: Int) -> Int {
        switch self {
        case .standard: 10_000_000
        case .pro: 30_000_000
        case .max: 100_000_000
        case .custom: Swift.max(100_000, custom)
        }
    }

    public func weeklyLimit(custom: Int) -> Int {
        fiveHourLimit(custom: custom) * 10
    }
}

public struct UsageEvent: Codable, Sendable, Equatable {
    public let provider: AIProviderID
    public let model: String
    public let project: String?
    public let timestamp: Date
    public let dedupKey: String
    public let input: Int
    public let output: Int
    public let cacheWrite: Int
    public let cacheRead: Int
    public let reasoning: Int

    public init(
        provider: AIProviderID,
        model: String,
        project: String?,
        timestamp: Date,
        dedupKey: String,
        input: Int,
        output: Int,
        cacheWrite: Int,
        cacheRead: Int,
        reasoning: Int = 0
    ) {
        self.provider = provider
        self.model = model
        self.project = project
        self.timestamp = timestamp
        self.dedupKey = dedupKey
        self.input = input
        self.output = output
        self.cacheWrite = cacheWrite
        self.cacheRead = cacheRead
        self.reasoning = reasoning
    }

    public var totalTokens: Int {
        input + output + cacheWrite + cacheRead
    }

    /// 估算额度口径加权 token（输出权重高、缓存读权重低）
    public var weightedTokens: Int {
        input + output * 5 + Int(Double(cacheWrite) * 1.25) + Int(Double(cacheRead) * 0.1)
    }
}

public struct QuotaWindow: Codable, Sendable, Equatable {
    public enum Kind: String, Codable, Sendable {
        case fiveHour
        case weekly
        case weeklyOpus
    }

    public enum Source: String, Codable, Sendable {
        case official
        case estimated
    }

    public let kind: Kind
    public let usedPercent: Double     // 0...100
    public let resetsAt: Date?
    public let source: Source

    public init(kind: Kind, usedPercent: Double, resetsAt: Date?, source: Source) {
        self.kind = kind
        self.usedPercent = min(100, max(0, usedPercent))
        self.resetsAt = resetsAt
        self.source = source
    }
}

public struct ModelBreakdown: Sendable, Equatable, Identifiable {
    public var id: String { model }
    public let model: String
    public let tokens: Int
    public let costUSD: Double

    public init(model: String, tokens: Int, costUSD: Double) {
        self.model = model
        self.tokens = tokens
        self.costUSD = costUSD
    }
}

public struct ProjectBreakdown: Sendable, Equatable, Identifiable {
    public var id: String { project }
    public let project: String
    public let tokens: Int
    public let costUSD: Double

    public init(project: String, tokens: Int, costUSD: Double) {
        self.project = project
        self.tokens = tokens
        self.costUSD = costUSD
    }
}

public struct HourlyBucket: Sendable, Equatable, Identifiable {
    public var id: Date { hourStart }
    public let hourStart: Date
    public let tokens: Int
    public let costUSD: Double

    public init(hourStart: Date, tokens: Int, costUSD: Double) {
        self.hourStart = hourStart
        self.tokens = tokens
        self.costUSD = costUSD
    }
}

public struct ProviderUsageSummary: Sendable, Equatable, Identifiable {
    public var id: AIProviderID { provider }
    public let provider: AIProviderID
    public let installed: Bool
    public let planLabel: String?
    public let fiveHour: QuotaWindow?
    public let weekly: QuotaWindow?
    public let todayTokens: Int
    public let weekTokens: Int
    public let monthTokens: Int
    public let todayCostUSD: Double
    public let weekCostUSD: Double
    public let monthCostUSD: Double
    public let burnRateTokensPerMin: Double
    public let estimatedExhaustion: TimeInterval?
    public let byModel: [ModelBreakdown]
    public let byProject: [ProjectBreakdown]
    public let hourly24: [HourlyBucket]
    public let lastUpdated: Date
    public let parseErrors: Int

    public init(
        provider: AIProviderID,
        installed: Bool,
        planLabel: String? = nil,
        fiveHour: QuotaWindow? = nil,
        weekly: QuotaWindow? = nil,
        todayTokens: Int = 0,
        weekTokens: Int = 0,
        monthTokens: Int = 0,
        todayCostUSD: Double = 0,
        weekCostUSD: Double = 0,
        monthCostUSD: Double = 0,
        burnRateTokensPerMin: Double = 0,
        estimatedExhaustion: TimeInterval? = nil,
        byModel: [ModelBreakdown] = [],
        byProject: [ProjectBreakdown] = [],
        hourly24: [HourlyBucket] = [],
        lastUpdated: Date = Date(),
        parseErrors: Int = 0
    ) {
        self.provider = provider
        self.installed = installed
        self.planLabel = planLabel
        self.fiveHour = fiveHour
        self.weekly = weekly
        self.todayTokens = todayTokens
        self.weekTokens = weekTokens
        self.monthTokens = monthTokens
        self.todayCostUSD = todayCostUSD
        self.weekCostUSD = weekCostUSD
        self.monthCostUSD = monthCostUSD
        self.burnRateTokensPerMin = burnRateTokensPerMin
        self.estimatedExhaustion = estimatedExhaustion
        self.byModel = byModel
        self.byProject = byProject
        self.hourly24 = hourly24
        self.lastUpdated = lastUpdated
        self.parseErrors = parseErrors
    }
}

public struct AIUsageSnapshot: Sendable, Equatable {
    public var providers: [AIProviderID: ProviderUsageSummary]

    public init(providers: [AIProviderID: ProviderUsageSummary] = [:]) {
        self.providers = providers
    }

    public var todayTokens: Int {
        providers.values.reduce(0) { $0 + $1.todayTokens }
    }

    public var todayCostUSD: Double {
        providers.values.reduce(0) { $0 + $1.todayCostUSD }
    }

    public func summary(for id: AIProviderID) -> ProviderUsageSummary? {
        providers[id]
    }

    public var orderedProviders: [ProviderUsageSummary] {
        let indexMap = Dictionary(uniqueKeysWithValues: AIProviderID.allCases.enumerated().map { ($0.element, $0.offset) })
        return providers.values.sorted { lhs, rhs in
            let lhsActive = lhs.installed && (lhs.todayTokens > 0 || lhs.weekTokens > 0 || (lhs.fiveHour?.usedPercent ?? 0) > 0)
            let rhsActive = rhs.installed && (rhs.todayTokens > 0 || rhs.weekTokens > 0 || (rhs.fiveHour?.usedPercent ?? 0) > 0)
            if lhsActive != rhsActive { return lhsActive }
            if lhs.installed != rhs.installed { return lhs.installed }
            return (indexMap[lhs.provider] ?? 999) < (indexMap[rhs.provider] ?? 999)
        }
    }

    public var antigravitySummary: ProviderUsageSummary? { providers[.antigravity] }
    public var claudeSummary: ProviderUsageSummary? { providers[.claudeCode] }
    public var codexSummary: ProviderUsageSummary? { providers[.codex] }
}

public struct AIUsageConfig: Sendable, Equatable {
    public var claudeEnabled: Bool
    public var codexEnabled: Bool
    public var antigravityEnabled: Bool
    public var openClawEnabled: Bool
    public var qwenCodeEnabled: Bool
    public var kimiCodeEnabled: Bool
    public var traeEnabled: Bool
    public var codeBuddyEnabled: Bool
    public var qoderEnabled: Bool
    public var openCodeEnabled: Bool

    public var claudePlan: ClaudePlan
    public var claudeCustom5hLimit: Int
    public var claudeUseOfficialOAuth: Bool
    public var antigravityPlan: AntigravityPlan
    public var antigravityCustom5hLimit: Int
    public var domesticPlan: DomesticAgentPlan
    public var domesticCustom5hLimit: Int

    public var claudeProjectsDir: URL?
    public var codexSessionsDir: URL?
    public var antigravityBrainDir: URL?
    public var customAgentDirs: [AIProviderID: [URL]]

    public init(
        claudeEnabled: Bool = true,
        codexEnabled: Bool = true,
        antigravityEnabled: Bool = true,
        openClawEnabled: Bool = false,
        qwenCodeEnabled: Bool = false,
        kimiCodeEnabled: Bool = false,
        traeEnabled: Bool = false,
        codeBuddyEnabled: Bool = false,
        qoderEnabled: Bool = false,
        openCodeEnabled: Bool = false,
        claudePlan: ClaudePlan = .max5x,
        claudeCustom5hLimit: Int = 35_000_000,
        claudeUseOfficialOAuth: Bool = false,
        antigravityPlan: AntigravityPlan = .pro,
        antigravityCustom5hLimit: Int = 20_000_000,
        domesticPlan: DomesticAgentPlan = .pro,
        domesticCustom5hLimit: Int = 30_000_000,
        claudeProjectsDir: URL? = nil,
        codexSessionsDir: URL? = nil,
        antigravityBrainDir: URL? = nil,
        customAgentDirs: [AIProviderID: [URL]] = [:]
    ) {
        self.claudeEnabled = claudeEnabled
        self.codexEnabled = codexEnabled
        self.antigravityEnabled = antigravityEnabled
        self.openClawEnabled = openClawEnabled
        self.qwenCodeEnabled = qwenCodeEnabled
        self.kimiCodeEnabled = kimiCodeEnabled
        self.traeEnabled = traeEnabled
        self.codeBuddyEnabled = codeBuddyEnabled
        self.qoderEnabled = qoderEnabled
        self.openCodeEnabled = openCodeEnabled
        self.claudePlan = claudePlan
        self.claudeCustom5hLimit = claudeCustom5hLimit
        self.claudeUseOfficialOAuth = claudeUseOfficialOAuth
        self.antigravityPlan = antigravityPlan
        self.antigravityCustom5hLimit = antigravityCustom5hLimit
        self.domesticPlan = domesticPlan
        self.domesticCustom5hLimit = domesticCustom5hLimit
        self.claudeProjectsDir = claudeProjectsDir
        self.codexSessionsDir = codexSessionsDir
        self.antigravityBrainDir = antigravityBrainDir
        self.customAgentDirs = customAgentDirs
    }

    public func isEnabled(_ provider: AIProviderID) -> Bool {
        switch provider {
        case .antigravity: antigravityEnabled
        case .claudeCode: claudeEnabled
        case .codex: codexEnabled
        case .openClaw: openClawEnabled
        case .qwenCode: qwenCodeEnabled
        case .kimiCode: kimiCodeEnabled
        case .trae: traeEnabled
        case .codeBuddy: codeBuddyEnabled
        case .qoder: qoderEnabled
        case .openCode: openCodeEnabled
        }
    }
}

public enum TokenFormat {
    /// 紧凑格式：如 "1.2M"、"43.5K"、"820"
    public static func compact(_ count: Int) -> String {
        let v = Double(max(0, count))
        if v >= 1_000_000_000 { return String(format: "%.2fB", v / 1_000_000_000) }
        if v >= 1_000_000 { return String(format: "%.2fM", v / 1_000_000) }
        if v >= 1_000 { return String(format: "%.1fK", v / 1_000) }
        return "\(Int(v))"
    }

    public static func usd(_ value: Double) -> String {
        if value >= 100 { return String(format: "$%.0f", value) }
        if value >= 10 { return String(format: "$%.1f", value) }
        return String(format: "$%.2f", value)
    }
}
