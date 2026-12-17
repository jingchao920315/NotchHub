import Foundation

// MARK: - Codex 与 Claude Code 本地日志解析器

public struct CodexRateLimitSample: Sendable, Equatable {
    public let timestamp: Date
    public let primary: QuotaWindow?
    public let secondary: QuotaWindow?
    public let planType: String?

    public init(timestamp: Date, primary: QuotaWindow?, secondary: QuotaWindow?, planType: String?) {
        self.timestamp = timestamp
        self.primary = primary
        self.secondary = secondary
        self.planType = planType
    }
}

public struct ParsedFileResult: Sendable {
    public var events: [UsageEvent] = []
    public var codexRateLimit: CodexRateLimitSample?
    public var parseErrors: Int = 0
}

enum DateParser {
    static func parseISO8601(_ string: String) -> Date? {
        let withFrac = ISO8601DateFormatter()
        withFrac.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = withFrac.date(from: string) { return d }

        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        return plain.date(from: string)
    }

    static func parseFlexible(_ any: Any?) -> Date? {
        if let s = any as? String {
            if let d = parseISO8601(s) { return d }
            if let num = Double(s) {
                return dateFromEpoch(num)
            }
            return nil
        }
        if let num = (any as? NSNumber)?.doubleValue {
            return dateFromEpoch(num)
        }
        return nil
    }

    private static func dateFromEpoch(_ raw: Double) -> Date? {
        guard raw > 1_000_000_000 else { return nil }
        let seconds = raw > 100_000_000_000 ? raw / 1000.0 : raw
        return Date(timeIntervalSince1970: seconds)
    }
}

public enum CodexParser {
    private struct TotalUsage: Equatable {
        var input: Int
        var cachedInput: Int
        var cacheWrite: Int
        var output: Int
        var reasoning: Int
    }

    private static let patTokenCount = Data("\"token_count\"".utf8)
    private static let patTurnContext = Data("\"turn_context\"".utf8)
    private static let patSessionMeta = Data("\"session_meta\"".utf8)

    public static func parseFile(at url: URL) -> ParsedFileResult {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return ParsedFileResult()
        }
        return parseData(data, fileName: url.lastPathComponent)
    }

    public static func parseContent(_ content: String, fileName: String) -> ParsedFileResult {
        parseData(Data(content.utf8), fileName: fileName)
    }

    public static func parseData(_ data: Data, fileName: String) -> ParsedFileResult {
        var result = ParsedFileResult()
        var currentModel = "codex"
        var currentProject: String?
        var prevTotal: TotalUsage?
        var lineIndex = 0

        forEachLine(in: data) { lineData in
            lineIndex += 1
            // 按字节快速预过滤，避免对庞大工具输出行做 String 转换与 JSON 解析
            guard lineData.range(of: patTokenCount) != nil
                    || lineData.range(of: patTurnContext) != nil
                    || lineData.range(of: patSessionMeta) != nil else { return }
            guard let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else {
                result.parseErrors += 1
                return
            }
            guard let type = obj["type"] as? String else { return }
            let ts = (obj["timestamp"] as? String).flatMap(DateParser.parseISO8601)

            if type == "session_meta", let payload = obj["payload"] as? [String: Any] {
                if let cwd = payload["cwd"] as? String, !cwd.isEmpty {
                    currentProject = (cwd as NSString).lastPathComponent
                }
                return
            }

            if type == "turn_context", let payload = obj["payload"] as? [String: Any] {
                if let m = payload["model"] as? String, !m.isEmpty { currentModel = m }
                if let cwd = payload["cwd"] as? String, !cwd.isEmpty {
                    currentProject = (cwd as NSString).lastPathComponent
                }
                return
            }

            guard type == "event_msg",
                  let payload = obj["payload"] as? [String: Any],
                  (payload["type"] as? String) == "token_count",
                  let timestamp = ts else { return }

            // 1. 提取官方 rate_limits（忽略 null，避免覆盖已有非空值）
            if let rl = payload["rate_limits"] as? [String: Any] {
                let primary = parseQuotaWindow(rl["primary"] as? [String: Any], defaultKind: .fiveHour)
                let secondary = parseQuotaWindow(rl["secondary"] as? [String: Any], defaultKind: .weekly)
                let plan = rl["plan_type"] as? String
                if primary != nil || secondary != nil {
                    if result.codexRateLimit == nil || timestamp >= result.codexRateLimit!.timestamp {
                        result.codexRateLimit = CodexRateLimitSample(
                            timestamp: timestamp, primary: primary, secondary: secondary, planType: plan
                        )
                    }
                }
            }

            // 2. 从 total_token_usage 差值计算增量（避免重复计数）
            guard let info = payload["info"] as? [String: Any],
                  let totalDict = info["total_token_usage"] as? [String: Any] else { return }

            let total = TotalUsage(
                input: intVal(totalDict["input_tokens"]),
                cachedInput: intVal(totalDict["cached_input_tokens"]),
                cacheWrite: intVal(totalDict["cache_write_input_tokens"]),
                output: intVal(totalDict["output_tokens"]),
                reasoning: intVal(totalDict["reasoning_output_tokens"])
            )

            let delta: TotalUsage
            if let prev = prevTotal,
               total.input >= prev.input,
               total.output >= prev.output,
               total.cachedInput >= prev.cachedInput,
               total.cacheWrite >= prev.cacheWrite {
                delta = TotalUsage(
                    input: total.input - prev.input,
                    cachedInput: total.cachedInput - prev.cachedInput,
                    cacheWrite: total.cacheWrite - prev.cacheWrite,
                    output: total.output - prev.output,
                    reasoning: max(0, total.reasoning - prev.reasoning)
                )
            } else if prevTotal == nil, let lastDict = info["last_token_usage"] as? [String: Any] {
                delta = TotalUsage(
                    input: intVal(lastDict["input_tokens"]),
                    cachedInput: intVal(lastDict["cached_input_tokens"]),
                    cacheWrite: intVal(lastDict["cache_write_input_tokens"]),
                    output: intVal(lastDict["output_tokens"]),
                    reasoning: intVal(lastDict["reasoning_output_tokens"])
                )
            } else {
                delta = total
            }
            prevTotal = total

            // Codex 日志中 input_tokens 包含 cached_input_tokens，拆分避免总和翻倍
            let nonCachedInput = max(0, delta.input - delta.cachedInput)
            let event = UsageEvent(
                provider: .codex,
                model: currentModel,
                project: currentProject,
                timestamp: timestamp,
                dedupKey: "codex:\(fileName):\(lineIndex)",
                input: nonCachedInput,
                output: delta.output,
                cacheWrite: delta.cacheWrite,
                cacheRead: delta.cachedInput,
                reasoning: delta.reasoning
            )
            if event.totalTokens > 0 {
                result.events.append(event)
            }
        }
        return result
    }

    private static func parseQuotaWindow(_ dict: [String: Any]?, defaultKind: QuotaWindow.Kind) -> QuotaWindow? {
        guard let dict, let used = doubleVal(dict["used_percent"]) else { return nil }
        let mins = intVal(dict["window_minutes"])
        let kind: QuotaWindow.Kind = mins >= 10000 ? .weekly : (mins > 0 ? .fiveHour : defaultKind)
        let resetsAt: Date? = doubleVal(dict["resets_at"]).map { Date(timeIntervalSince1970: $0) }
        return QuotaWindow(kind: kind, usedPercent: used, resetsAt: resetsAt, source: .official)
    }

    private static func intVal(_ any: Any?) -> Int { (any as? NSNumber)?.intValue ?? 0 }
    private static func doubleVal(_ any: Any?) -> Double? { (any as? NSNumber)?.doubleValue }
}

public enum ClaudeParser {
    private static let patAssistant = Data("\"assistant\"".utf8)
    private static let patUsage = Data("\"usage\"".utf8)

    public static func parseFile(at url: URL) -> ParsedFileResult {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return ParsedFileResult()
        }
        return parseData(data, fallbackProject: projectName(from: url))
    }

    public static func parseContent(_ content: String, fallbackProject: String? = nil) -> ParsedFileResult {
        parseData(Data(content.utf8), fallbackProject: fallbackProject)
    }

    public static func parseData(_ data: Data, fallbackProject: String? = nil) -> ParsedFileResult {
        var result = ParsedFileResult()
        var lineIndex = 0

        forEachLine(in: data) { lineData in
            lineIndex += 1
            // 按字节快速预过滤：跳过 user/tool_result 等超大行，只保留含 usage 的 assistant 响应
            guard lineData.range(of: patAssistant) != nil,
                  lineData.range(of: patUsage) != nil else { return }
            guard let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else {
                result.parseErrors += 1
                return
            }
            guard (obj["type"] as? String) == "assistant",
                  let tsRaw = obj["timestamp"] as? String,
                  let timestamp = DateParser.parseISO8601(tsRaw),
                  let msg = obj["message"] as? [String: Any],
                  let usage = msg["usage"] as? [String: Any] else { return }

            let model = (msg["model"] as? String) ?? "claude"
            if model == "<synthetic>" { return }

            let input = intVal(usage["input_tokens"])
            let output = intVal(usage["output_tokens"])
            let cacheWrite = intVal(usage["cache_creation_input_tokens"])
            let cacheRead = intVal(usage["cache_read_input_tokens"])
            let details = usage["output_tokens_details"] as? [String: Any]
            let reasoning = intVal(details?["thinking_tokens"])

            guard input + output + cacheWrite + cacheRead > 0 else { return }

            let reqId = obj["requestId"] as? String ?? ""
            let msgId = msg["id"] as? String ?? "line-\(lineIndex)-\(tsRaw)"
            let dedupKey = "claude:\(reqId):\(msgId)"
            let project = (obj["cwd"] as? String).flatMap { $0.isEmpty ? nil : ($0 as NSString).lastPathComponent } ?? fallbackProject

            result.events.append(UsageEvent(
                provider: .claudeCode,
                model: model,
                project: project,
                timestamp: timestamp,
                dedupKey: dedupKey,
                input: input,
                output: output,
                cacheWrite: cacheWrite,
                cacheRead: cacheRead,
                reasoning: reasoning
            ))
        }
        return result
    }

    /// 跨/同文件对 Claude 流式同一 message.id 去重，保留 token 总量更大者（相等取较晚者）
    public static func deduplicate(_ events: [UsageEvent]) -> [UsageEvent] {
        var map: [String: UsageEvent] = [:]
        map.reserveCapacity(events.count)
        for ev in events {
            if let existing = map[ev.dedupKey] {
                if ev.totalTokens > existing.totalTokens ||
                    (ev.totalTokens == existing.totalTokens && ev.timestamp > existing.timestamp) {
                    map[ev.dedupKey] = ev
                }
            } else {
                map[ev.dedupKey] = ev
            }
        }
        return map.values.sorted { $0.timestamp < $1.timestamp }
    }

    private static func projectName(from url: URL) -> String? {
        let dir = url.deletingLastPathComponent().lastPathComponent
        guard !dir.isEmpty, dir != "projects" else { return nil }
        return dir
    }

    private static func intVal(_ any: Any?) -> Int { (any as? NSNumber)?.intValue ?? 0 }
}

// MARK: - Antigravity 本地 transcript.jsonl 解析器

public enum AntigravityParser {
    private static let patPlanner = Data("\"PLANNER_RESPONSE\"".utf8)
    private static let patOutputTokens = Data("\"output_tokens\"".utf8)

    public static func parseFile(at url: URL) -> ParsedFileResult {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return ParsedFileResult()
        }
        // 路径格式：<brain>/<conversation-id>/.system_generated/logs/transcript.jsonl
        let convID = url.deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().lastPathComponent
        return parseData(data, conversationID: convID)
    }

    public static func parseContent(_ content: String, conversationID: String = "local") -> ParsedFileResult {
        parseData(Data(content.utf8), conversationID: conversationID)
    }

    public static func parseData(_ data: Data, conversationID: String = "local") -> ParsedFileResult {
        var result = ParsedFileResult()
        var lineIndex = 0

        forEachLine(in: data) { lineData in
            lineIndex += 1
            guard lineData.range(of: patPlanner) != nil,
                  lineData.range(of: patOutputTokens) != nil else { return }
            guard let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else {
                result.parseErrors += 1
                return
            }
            guard (obj["type"] as? String) == "PLANNER_RESPONSE",
                  let tsRaw = obj["created_at"] as? String,
                  let timestamp = DateParser.parseISO8601(tsRaw) else { return }

            let model = (obj["model"] as? String) ?? "antigravity"
            let input = intVal(obj["input_tokens"])
            let output = intVal(obj["output_tokens"])
            let cacheRead = intVal(obj["cache_read_tokens"])
            let cacheWrite = intVal(obj["cache_write_tokens"])
            let thinking = intVal(obj["thinking_tokens"])
            guard input + output + cacheWrite + cacheRead > 0 else { return }

            let step = intVal(obj["step_index"])
            let dedupKey = "agy:\(conversationID):\(step):\(lineIndex)"
            let shortProj = conversationID.count >= 8 ? String(conversationID.prefix(8)) : (conversationID.isEmpty ? nil : conversationID)

            result.events.append(UsageEvent(
                provider: .antigravity,
                model: model,
                project: shortProj,
                timestamp: timestamp,
                dedupKey: dedupKey,
                input: input,
                output: output,
                cacheWrite: cacheWrite,
                cacheRead: cacheRead,
                reasoning: thinking
            ))
        }
        return result
    }

    private static func intVal(_ any: Any?) -> Int { (any as? NSNumber)?.intValue ?? 0 }
}

// MARK: - OpenClaw / 智谱 AutoClaw 会话日志解析器

public enum OpenClawParser {
    private static let patUsage = Data("\"usage\"".utf8)

    public static func parseFile(at url: URL) -> ParsedFileResult {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe) else {
            return ParsedFileResult()
        }
        let sessionFallback = url.deletingPathExtension().lastPathComponent
        return parseData(data, sessionName: sessionFallback)
    }

    public static func parseContent(_ content: String, sessionName: String = "openclaw") -> ParsedFileResult {
        parseData(Data(content.utf8), sessionName: sessionName)
    }

    public static func parseData(_ data: Data, sessionName: String = "openclaw") -> ParsedFileResult {
        var result = ParsedFileResult()
        var lineIndex = 0

        forEachLine(in: data) { lineData in
            lineIndex += 1
            guard lineData.range(of: patUsage) != nil else { return }
            guard let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else {
                result.parseErrors += 1
                return
            }
            guard (obj["type"] as? String) == "message",
                  let msg = obj["message"] as? [String: Any],
                  (msg["role"] as? String) == "assistant",
                  let usage = msg["usage"] as? [String: Any] else { return }

            guard let timestamp = DateParser.parseFlexible(obj["timestamp"])
                    ?? DateParser.parseFlexible(msg["timestamp"]) else { return }

            let rawModel = (msg["model"] as? String) ?? "openclaw"
            if rawModel == "<synthetic>" || rawModel == "gateway-injected" { return }

            let providerPrefix = (msg["provider"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let model: String
            if !providerPrefix.isEmpty, providerPrefix != "openclaw", !rawModel.contains("/") {
                model = "\(providerPrefix)/\(rawModel)"
            } else {
                model = rawModel
            }

            let counts = UsageTokenExtractor.extract(from: usage)
            guard counts.input + counts.output + counts.cacheWrite + counts.cacheRead > 0 else { return }

            let msgID = (obj["id"] as? String) ?? (msg["id"] as? String) ?? "line-\(lineIndex)"
            result.events.append(UsageEvent(
                provider: .openClaw,
                model: model,
                project: sessionName.isEmpty ? nil : sessionName,
                timestamp: timestamp,
                dedupKey: "openclaw:\(sessionName):\(msgID)",
                input: counts.input,
                output: counts.output,
                cacheWrite: counts.cacheWrite,
                cacheRead: counts.cacheRead,
                reasoning: counts.reasoning
            ))
        }
        return result
    }
}

// MARK: - 国内及通用本地 Coding Agent 解析器（Qwen / Kimi / Trae / CodeBuddy / Qoder / OpenCode）

public enum GenericAgentUsageParser {
    private static let hintNeedles: [Data] = [
        Data("\"usage\"".utf8),
        Data("\"token_usage\"".utf8),
        Data("\"usageMetadata\"".utf8),
        Data("\"tokens\"".utf8),
        Data("\"input_tokens\"".utf8),
        Data("\"prompt_tokens\"".utf8),
    ]

    public static func parseFile(at url: URL, provider: AIProviderID, fallbackDate: Date? = nil) -> ParsedFileResult {
        guard let data = try? Data(contentsOf: url, options: .mappedIfSafe), !data.isEmpty else {
            return ParsedFileResult()
        }
        let ext = url.pathExtension.lowercased()
        let fallbackProj = fallbackProjectName(from: url)
        let name = url.lastPathComponent
        if ext == "json" {
            return parseSingleJSONData(
                data,
                provider: provider,
                fileName: name,
                fallbackProject: fallbackProj,
                fallbackDate: fallbackDate
            )
        }
        return parseJSONLData(
            data,
            provider: provider,
            fileName: name,
            fallbackProject: fallbackProj,
            fallbackDate: fallbackDate
        )
    }

    public static func parseContent(
        _ content: String,
        provider: AIProviderID,
        fileName: String = "session.jsonl",
        isJSON: Bool = false,
        fallbackProject: String? = nil,
        fallbackDate: Date? = nil
    ) -> ParsedFileResult {
        let data = Data(content.utf8)
        if isJSON {
            return parseSingleJSONData(
                data,
                provider: provider,
                fileName: fileName,
                fallbackProject: fallbackProject,
                fallbackDate: fallbackDate
            )
        }
        return parseJSONLData(
            data,
            provider: provider,
            fileName: fileName,
            fallbackProject: fallbackProject,
            fallbackDate: fallbackDate
        )
    }

    private static func parseJSONLData(
        _ data: Data,
        provider: AIProviderID,
        fileName: String,
        fallbackProject: String?,
        fallbackDate: Date?
    ) -> ParsedFileResult {
        var result = ParsedFileResult()
        var currentModel = provider.compactName.lowercased()
        var currentProject = fallbackProject
        var lineIndex = 0

        forEachLine(in: data) { lineData in
            lineIndex += 1
            guard hintNeedles.contains(where: { lineData.range(of: $0) != nil }) else {
                // 仍然尝试捕捉单独的模型/项目上下文行（如 model 配置，但跳过超大非 hint 行）
                return
            }
            guard let obj = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any] else {
                result.parseErrors += 1
                return
            }
            extractFromObject(
                obj,
                provider: provider,
                keyPrefix: "\(provider.rawValue):\(fileName):\(lineIndex)",
                defaultModel: &currentModel,
                defaultProject: &currentProject,
                fallbackDate: fallbackDate,
                into: &result.events
            )
        }
        return result
    }

    private static func parseSingleJSONData(
        _ data: Data,
        provider: AIProviderID,
        fileName: String,
        fallbackProject: String?,
        fallbackDate: Date?
    ) -> ParsedFileResult {
        var result = ParsedFileResult()
        guard hintNeedles.contains(where: { data.range(of: $0) != nil }) else {
            return result
        }
        guard let root = try? JSONSerialization.jsonObject(with: data) else {
            result.parseErrors += 1
            return result
        }

        var currentModel = provider.compactName.lowercased()
        var currentProject = fallbackProject

        if let dict = root as? [String: Any] {
            if let cwd = dict["cwd"] as? String ?? dict["workspace"] as? String ?? dict["projectPath"] as? String, !cwd.isEmpty {
                currentProject = (cwd as NSString).lastPathComponent
            }
            if let m = dict["model"] as? String ?? dict["modelID"] as? String, !m.isEmpty {
                currentModel = m
            }
            let fileTs = DateParser.parseFlexible(dict["timestamp"] ?? dict["updatedAt"] ?? dict["createdAt"])
                ?? DateParser.parseFlexible((dict["time"] as? [String: Any])?["created"])
                ?? fallbackDate

            extractFromObject(
                dict,
                provider: provider,
                keyPrefix: "\(provider.rawValue):\(fileName)",
                defaultModel: &currentModel,
                defaultProject: &currentProject,
                fallbackDate: fileTs,
                into: &result.events
            )

            if let messages = dict["messages"] as? [[String: Any]] {
                for (idx, msg) in messages.enumerated() {
                    extractFromObject(
                        msg,
                        provider: provider,
                        keyPrefix: "\(provider.rawValue):\(fileName):m\(idx)",
                        defaultModel: &currentModel,
                        defaultProject: &currentProject,
                        fallbackDate: fileTs,
                        into: &result.events
                    )
                }
            }
            if let history = dict["history"] as? [[String: Any]] {
                for (idx, msg) in history.enumerated() {
                    extractFromObject(
                        msg,
                        provider: provider,
                        keyPrefix: "\(provider.rawValue):\(fileName):h\(idx)",
                        defaultModel: &currentModel,
                        defaultProject: &currentProject,
                        fallbackDate: fileTs,
                        into: &result.events
                    )
                }
            }
        } else if let arr = root as? [[String: Any]] {
            for (idx, item) in arr.enumerated() {
                extractFromObject(
                    item,
                    provider: provider,
                    keyPrefix: "\(provider.rawValue):\(fileName):a\(idx)",
                    defaultModel: &currentModel,
                    defaultProject: &currentProject,
                    fallbackDate: fallbackDate,
                    into: &result.events
                )
            }
        }
        return result
    }

    private static func extractFromObject(
        _ obj: [String: Any],
        provider: AIProviderID,
        keyPrefix: String,
        defaultModel: inout String,
        defaultProject: inout String?,
        fallbackDate: Date?,
        into events: inout [UsageEvent]
    ) {
        if let cwd = obj["cwd"] as? String ?? obj["workingDirectory"] as? String, !cwd.isEmpty {
            defaultProject = (cwd as NSString).lastPathComponent
        }
        if let m = obj["model"] as? String ?? obj["modelID"] as? String, !m.isEmpty {
            defaultModel = m
        }

        let messageDict = obj["message"] as? [String: Any]
        let payloadDict = obj["payload"] as? [String: Any]
        let timeDict = obj["time"] as? [String: Any]

        let model = (messageDict?["model"] as? String)
            ?? (payloadDict?["model"] as? String)
            ?? (obj["model"] as? String)
            ?? (obj["modelID"] as? String)
            ?? defaultModel
        if model == "<synthetic>" || model == "gateway-injected" { return }

        let usageDict = (messageDict?["usage"] as? [String: Any])
            ?? (payloadDict?["usage"] as? [String: Any])
            ?? (payloadDict?["token_usage"] as? [String: Any])
            ?? (obj["token_usage"] as? [String: Any])
            ?? (obj["usageMetadata"] as? [String: Any])
            ?? (obj["usage"] as? [String: Any])
            ?? (obj["tokens"] as? [String: Any])
        guard let usageDict else { return }

        let counts = UsageTokenExtractor.extract(from: usageDict)
        guard counts.input + counts.output + counts.cacheWrite + counts.cacheRead > 0 else { return }

        let ts = DateParser.parseFlexible(obj["timestamp"] ?? obj["created_at"] ?? obj["createdAt"] ?? obj["time"])
            ?? DateParser.parseFlexible(timeDict?["created"])
            ?? DateParser.parseFlexible(messageDict?["timestamp"])
            ?? DateParser.parseFlexible(payloadDict?["timestamp"])
            ?? fallbackDate
        guard let ts else { return }

        let explicitID = (obj["requestId"] as? String)
            ?? (obj["id"] as? String)
            ?? (messageDict?["id"] as? String)
            ?? (obj["message_id"] as? String)
        let dedupKey = explicitID.map { "\(provider.rawValue):\($0)" } ?? keyPrefix

        events.append(UsageEvent(
            provider: provider,
            model: model,
            project: defaultProject,
            timestamp: ts,
            dedupKey: dedupKey,
            input: counts.input,
            output: counts.output,
            cacheWrite: counts.cacheWrite,
            cacheRead: counts.cacheRead,
            reasoning: counts.reasoning
        ))
    }

    private static func fallbackProjectName(from url: URL) -> String? {
        let parent = url.deletingLastPathComponent().lastPathComponent
        let skip: Set<String> = ["sessions", "projects", "chats", "logs", "tmp", "message", "main", "agents", "chat", "ai-chat"]
        if !parent.isEmpty && !skip.contains(parent.lowercased()) {
            return parent
        }
        return nil
    }
}

private enum UsageTokenExtractor {
    struct Counts {
        var input: Int
        var output: Int
        var cacheWrite: Int
        var cacheRead: Int
        var reasoning: Int
    }

    static func extract(from usage: [String: Any]) -> Counts {
        // 1. Kimi wire.jsonl 格式: input_other / input_cache_read / input_cache_creation / output
        if usage["input_other"] != nil || usage["input_cache_read"] != nil {
            return Counts(
                input: intVal(usage["input_other"]),
                output: intVal(usage["output"] ?? usage["output_tokens"]),
                cacheWrite: intVal(usage["input_cache_creation"]),
                cacheRead: intVal(usage["input_cache_read"]),
                reasoning: intVal(usage["reasoning"])
            )
        }

        // 2. OpenCode 格式: { input, output, reasoning, cache: { read, write } }
        if let cacheDict = usage["cache"] as? [String: Any] {
            return Counts(
                input: intVal(usage["input"] ?? usage["input_tokens"]),
                output: intVal(usage["output"] ?? usage["output_tokens"]),
                cacheWrite: intVal(cacheDict["write"]),
                cacheRead: intVal(cacheDict["read"]),
                reasoning: intVal(usage["reasoning"])
            )
        }

        // 3. Gemini / Qwen CLI usageMetadata: { promptTokenCount, candidatesTokenCount, cachedContentTokenCount, thoughtsTokenCount }
        if usage["promptTokenCount"] != nil || usage["candidatesTokenCount"] != nil {
            let prompt = intVal(usage["promptTokenCount"])
            let cached = intVal(usage["cachedContentTokenCount"])
            return Counts(
                input: max(0, prompt - cached),
                output: intVal(usage["candidatesTokenCount"]),
                cacheWrite: 0,
                cacheRead: cached,
                reasoning: intVal(usage["thoughtsTokenCount"])
            )
        }

        // 4. Qwen / Gemini chats tokens: { input, output, cached, thoughts }
        if usage["cached"] != nil || usage["thoughts"] != nil {
            return Counts(
                input: intVal(usage["input"]),
                output: intVal(usage["output"]),
                cacheWrite: intVal(usage["cacheWrite"]),
                cacheRead: intVal(usage["cached"] ?? usage["cacheRead"]),
                reasoning: intVal(usage["thoughts"] ?? usage["reasoning"])
            )
        }

        // 5. OpenAI 兼容格式 (prompt_tokens / completion_tokens / cached_tokens)
        if usage["prompt_tokens"] != nil || usage["completion_tokens"] != nil {
            let prompt = intVal(usage["prompt_tokens"])
            let promptDetails = usage["prompt_tokens_details"] as? [String: Any]
            let compDetails = usage["completion_tokens_details"] as? [String: Any]
            let cached = intVal(usage["cached_tokens"] ?? promptDetails?["cached_tokens"])
            return Counts(
                input: max(0, prompt - cached),
                output: intVal(usage["completion_tokens"]),
                cacheWrite: intVal(usage["cache_creation_input_tokens"]),
                cacheRead: cached,
                reasoning: intVal(usage["reasoning_tokens"] ?? compDetails?["reasoning_tokens"])
            )
        }

        // 6. Anthropic / OpenClaw 标准格式
        let outDetails = usage["output_tokens_details"] as? [String: Any]
        return Counts(
            input: intVal(usage["input_tokens"] ?? usage["input"]),
            output: intVal(usage["output_tokens"] ?? usage["output"]),
            cacheWrite: intVal(usage["cache_creation_input_tokens"] ?? usage["cache_write_tokens"] ?? usage["cacheWrite"]),
            cacheRead: intVal(usage["cache_read_input_tokens"] ?? usage["cache_read_tokens"] ?? usage["cacheRead"]),
            reasoning: intVal(outDetails?["thinking_tokens"] ?? usage["thinking_tokens"] ?? usage["reasoning"])
        )
    }

    private static func intVal(_ any: Any?) -> Int { (any as? NSNumber)?.intValue ?? 0 }
}

/// 零数组分配按 0x0A 逐行扫描 Data（防止大文件 split 撑高内存峰值）
private func forEachLine(in data: Data, body: (Data) -> Void) {
    var start = data.startIndex
    let end = data.endIndex
    while start < end {
        let lineEnd = data[start..<end].firstIndex(of: 0x0A) ?? end
        if lineEnd > start {
            body(data[start..<lineEnd])
        }
        start = lineEnd < end ? data.index(after: lineEnd) : end
    }
}
