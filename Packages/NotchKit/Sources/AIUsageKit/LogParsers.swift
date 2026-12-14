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
