import Foundation

// MARK: - 增量文件缓存与 AI 用量监控器

public actor AIUsageMonitor {
    private struct FileStamp: Equatable {
        let mtime: Date
        let size: UInt64
    }

    private struct CachedEntry {
        let stamp: FileStamp
        let parsed: ParsedFileResult
    }

    private static let maxGenericFileSizeBytes: UInt64 = 20 * 1024 * 1024
    private static let skippedDirectoryNames: Set<String> = [
        "cache", "code cache", "gpucache", "cacheddata", "dawngraphitecache", "dawnwebgpucache",
        "node_modules", "extensions", "cachedextensionvsixs", "crashpad", "blob_storage",
        ".git", "skills", "memory", "canvas", "completions", "identity", "backups",
    ]

    private var codexCache: [URL: CachedEntry] = [:]
    private var claudeCache: [URL: CachedEntry] = [:]
    private var antigravityCache: [URL: CachedEntry] = [:]
    private var genericCaches: [AIProviderID: [URL: CachedEntry]] = [:]

    public init() {}

    public func refresh(config: AIUsageConfig, now: Date = Date()) async -> AIUsageSnapshot {
        var providers: [AIProviderID: ProviderUsageSummary] = [:]

        let home = FileManager.default.homeDirectoryForCurrentUser
        let codexDir = config.codexSessionsDir ?? home.appendingPathComponent(".codex/sessions")
        let claudeDir = config.claudeProjectsDir ?? home.appendingPathComponent(".claude/projects")
        let antigravityDir = config.antigravityBrainDir ?? home.appendingPathComponent(".gemini/antigravity/brain")

        if config.antigravityEnabled {
            providers[.antigravity] = scanAntigravity(
                dir: antigravityDir,
                plan: config.antigravityPlan,
                customLimit: config.antigravityCustom5hLimit,
                now: now
            )
        }

        if config.codexEnabled {
            providers[.codex] = scanCodex(dir: codexDir, now: now)
        }

        if config.claudeEnabled {
            var official: (fiveHour: QuotaWindow?, weekly: QuotaWindow?)?
            if config.claudeUseOfficialOAuth {
                official = await ClaudeOAuthClient.fetchQuota()
            }
            providers[.claudeCode] = scanClaude(
                dir: claudeDir,
                plan: config.claudePlan,
                customLimit: config.claudeCustom5hLimit,
                official: official,
                now: now
            )
        }

        for id in AIProviderID.allCases where id.isDomestic && config.isEnabled(id) {
            let dirs = config.customAgentDirs[id] ?? Self.defaultDirectories(for: id, home: home)
            providers[id] = scanDomesticAgent(
                provider: id,
                dirs: dirs,
                plan: config.domesticPlan,
                customLimit: config.domesticCustom5hLimit,
                now: now
            )
        }

        return AIUsageSnapshot(providers: providers)
    }

    public static func defaultDirectories(for provider: AIProviderID, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> [URL] {
        let appSupport = home.appendingPathComponent("Library/Application Support")
        switch provider {
        case .antigravity:
            return [home.appendingPathComponent(".gemini/antigravity/brain")]
        case .claudeCode:
            return [home.appendingPathComponent(".claude/projects")]
        case .codex:
            return [home.appendingPathComponent(".codex/sessions")]
        case .openClaw:
            return [
                home.appendingPathComponent(".openclaw/agents"),
                home.appendingPathComponent(".openclaw-autoclaw/agents"),
            ]
        case .qwenCode:
            return [
                home.appendingPathComponent(".qwen/projects"),
                home.appendingPathComponent(".qwen/sessions"),
                home.appendingPathComponent(".qwen/tmp"),
            ]
        case .kimiCode:
            return [
                home.appendingPathComponent(".kimi-code/sessions"),
                home.appendingPathComponent(".kimi/sessions"),
            ]
        case .trae:
            return [
                home.appendingPathComponent(".trae/sessions"),
                home.appendingPathComponent(".marscode/ai-chat"),
                home.appendingPathComponent(".marscode/chat"),
                appSupport.appendingPathComponent("Trae/User/globalStorage"),
            ]
        case .codeBuddy:
            return [
                home.appendingPathComponent(".codebuddy/logs"),
                appSupport.appendingPathComponent("CodeBuddyExtension/Data"),
            ]
        case .qoder:
            return [
                home.appendingPathComponent(".qoder"),
                appSupport.appendingPathComponent("Qoder/User/globalStorage"),
            ]
        case .openCode:
            return [home.appendingPathComponent(".local/share/opencode/storage/message")]
        }
    }

    private func scanCodex(dir: URL, now: Date) -> ProviderUsageSummary {
        let installed = FileManager.default.fileExists(atPath: dir.path)
        guard installed else {
            return ProviderUsageSummary(provider: .codex, installed: false, lastUpdated: now)
        }
        let files = Self.logFiles(in: dir, extensions: ["jsonl"])
        let cutoff = now.addingTimeInterval(-35 * 86400)
        var currentSet = Set(files)
        for key in codexCache.keys where !currentSet.contains(key) { codexCache.removeValue(forKey: key) }

        var allEvents: [UsageEvent] = []
        var latestRL: CodexRateLimitSample?
        var errors = 0

        for url in files {
            if files.count > 20, let mtime = Self.modDate(url), mtime < cutoff { continue }
            let parsed = loadOrParse(url: url, cache: &codexCache) { CodexParser.parseFile(at: $0) }
            allEvents.append(contentsOf: parsed.events)
            errors += parsed.parseErrors
            if let rl = parsed.codexRateLimit {
                if latestRL == nil || rl.timestamp >= latestRL!.timestamp { latestRL = rl }
            }
        }
        currentSet.removeAll()

        return QuotaAggregator.summarizeCodex(
            events: allEvents,
            latestRateLimit: latestRL,
            installed: true,
            parseErrors: errors,
            now: now
        )
    }

    private func scanClaude(
        dir: URL,
        plan: ClaudePlan,
        customLimit: Int,
        official: (fiveHour: QuotaWindow?, weekly: QuotaWindow?)?,
        now: Date
    ) -> ProviderUsageSummary {
        let installed = FileManager.default.fileExists(atPath: dir.path)
        guard installed else {
            return ProviderUsageSummary(provider: .claudeCode, installed: false, lastUpdated: now)
        }
        let files = Self.logFiles(in: dir, extensions: ["jsonl"])
        let cutoff = now.addingTimeInterval(-35 * 86400)
        let currentSet = Set(files)
        for key in claudeCache.keys where !currentSet.contains(key) { claudeCache.removeValue(forKey: key) }

        var rawEvents: [UsageEvent] = []
        var errors = 0
        for url in files {
            if files.count > 20, let mtime = Self.modDate(url), mtime < cutoff { continue }
            let parsed = loadOrParse(url: url, cache: &claudeCache) { ClaudeParser.parseFile(at: $0) }
            rawEvents.append(contentsOf: parsed.events)
            errors += parsed.parseErrors
        }

        let deduped = ClaudeParser.deduplicate(rawEvents)
        return QuotaAggregator.summarizeClaude(
            events: deduped,
            plan: plan,
            custom5hLimit: customLimit,
            officialQuota: official,
            installed: true,
            parseErrors: errors,
            now: now
        )
    }

    private func scanAntigravity(
        dir: URL,
        plan: AntigravityPlan,
        customLimit: Int,
        now: Date
    ) -> ProviderUsageSummary {
        let installed = FileManager.default.fileExists(atPath: dir.path)
        guard installed else {
            return ProviderUsageSummary(provider: .antigravity, installed: false, lastUpdated: now)
        }
        let files = Self.antigravityTranscriptFiles(in: dir)
        let cutoff = now.addingTimeInterval(-35 * 86400)
        let currentSet = Set(files)
        for key in antigravityCache.keys where !currentSet.contains(key) { antigravityCache.removeValue(forKey: key) }

        var events: [UsageEvent] = []
        var errors = 0
        for url in files {
            if files.count > 20, let mtime = Self.modDate(url), mtime < cutoff { continue }
            let parsed = loadOrParse(url: url, cache: &antigravityCache) { AntigravityParser.parseFile(at: $0) }
            events.append(contentsOf: parsed.events)
            errors += parsed.parseErrors
        }

        return QuotaAggregator.summarizeAntigravity(
            events: events,
            plan: plan,
            custom5hLimit: customLimit,
            installed: true,
            parseErrors: errors,
            now: now
        )
    }

    private func scanDomesticAgent(
        provider: AIProviderID,
        dirs: [URL],
        plan: DomesticAgentPlan,
        customLimit: Int,
        now: Date
    ) -> ProviderUsageSummary {
        let existingDirs = dirs.filter { FileManager.default.fileExists(atPath: $0.path) }
        guard !existingDirs.isEmpty else {
            return ProviderUsageSummary(provider: provider, installed: false, lastUpdated: now)
        }

        var files: [URL] = []
        for dir in existingDirs {
            files.append(contentsOf: Self.logFiles(in: dir, extensions: ["jsonl", "json"]))
        }

        var cache = genericCaches[provider] ?? [:]
        let currentSet = Set(files)
        for key in cache.keys where !currentSet.contains(key) { cache.removeValue(forKey: key) }

        let cutoff = now.addingTimeInterval(-35 * 86400)
        var rawEvents: [UsageEvent] = []
        var errors = 0

        for url in files {
            let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
            let size = (attrs?[.size] as? NSNumber)?.uint64Value ?? 0
            guard size > 0, size <= Self.maxGenericFileSizeBytes else { continue }
            let mtime = attrs?[.modificationDate] as? Date
            if files.count > 20, let mtime, mtime < cutoff { continue }

            let parsed = loadOrParse(url: url, cache: &cache) { targetURL in
                if provider == .openClaw {
                    return OpenClawParser.parseFile(at: targetURL)
                }
                return GenericAgentUsageParser.parseFile(at: targetURL, provider: provider, fallbackDate: mtime)
            }
            rawEvents.append(contentsOf: parsed.events)
            errors += parsed.parseErrors
        }

        genericCaches[provider] = cache
        let deduped = ClaudeParser.deduplicate(rawEvents)
        return QuotaAggregator.summarizeDomestic(
            provider: provider,
            events: deduped,
            plan: plan,
            custom5hLimit: customLimit,
            installed: true,
            parseErrors: errors,
            now: now
        )
    }

    private func loadOrParse(
        url: URL,
        cache: inout [URL: CachedEntry],
        parse: (URL) -> ParsedFileResult
    ) -> ParsedFileResult {
        if let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
           let mtime = attrs[.modificationDate] as? Date,
           let size = (attrs[.size] as? NSNumber)?.uint64Value {
            let stamp = FileStamp(mtime: mtime, size: size)
            if let hit = cache[url], hit.stamp == stamp {
                return hit.parsed
            }
            let parsed = autoreleasepool { parse(url) }
            cache[url] = CachedEntry(stamp: stamp, parsed: parsed)
            return parsed
        }
        return autoreleasepool { parse(url) }
    }

    private static func modDate(_ url: URL) -> Date? {
        (try? FileManager.default.attributesOfItem(atPath: url.path))?[.modificationDate] as? Date
    }

    /// 只读取每个会话的 .system_generated/logs/transcript.jsonl，跳过 transcript_full.jsonl 和 scratch/
    private static func antigravityTranscriptFiles(in brainDir: URL) -> [URL] {
        guard let subdirs = try? FileManager.default.contentsOfDirectory(
            at: brainDir,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        var out: [URL] = []
        for convDir in subdirs {
            let logURL = convDir.appendingPathComponent(".system_generated/logs/transcript.jsonl")
            if FileManager.default.fileExists(atPath: logURL.path) {
                out.append(logURL)
            }
        }
        return out
    }

    private static func logFiles(in root: URL, extensions: Set<String>) -> [URL] {
        guard let enumerator = FileManager.default.enumerator(
            at: root,
            includingPropertiesForKeys: [.isRegularFileKey, .isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) else { return [] }
        var out: [URL] = []
        for case let url as URL in enumerator {
            let values = try? url.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey])
            if values?.isDirectory == true {
                if skippedDirectoryNames.contains(url.lastPathComponent.lowercased()) {
                    enumerator.skipDescendants()
                }
                continue
            }
            if values?.isRegularFile == true, extensions.contains(url.pathExtension.lowercased()) {
                out.append(url)
            }
        }
        return out
    }
}
