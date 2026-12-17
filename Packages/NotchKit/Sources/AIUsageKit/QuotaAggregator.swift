import Foundation

// MARK: - 5h 会话块切分、周窗口汇总、耗尽预测与分维统计

public struct SessionBlock: Sendable, Equatable {
    public let start: Date
    public let end: Date
    public let totalTokens: Int
    public let weightedTokens: Int
    public let costUSD: Double
}

public enum QuotaAggregator {
    /// 将升序事件切分为 5 小时块（块起点向下取整到整点，与 ccusage 一致）
    public static func buildFiveHourBlocks(events: [UsageEvent], calendar: Calendar = .current) -> [SessionBlock] {
        let sorted = events.sorted { $0.timestamp < $1.timestamp }
        var blocks: [SessionBlock] = []
        var blockStart: Date?
        var blockEnd: Date?
        var totalTok = 0
        var weightedTok = 0
        var cost = 0.0

        func flush() {
            if let s = blockStart, let e = blockEnd {
                blocks.append(SessionBlock(start: s, end: e, totalTokens: totalTok, weightedTokens: weightedTok, costUSD: cost))
            }
        }

        for ev in sorted {
            if let end = blockEnd, ev.timestamp < end {
                totalTok += ev.totalTokens
                weightedTok += ev.weightedTokens
                cost += PricingTable.costUSD(for: ev)
            } else {
                flush()
                let floored = floorToHour(ev.timestamp, calendar: calendar)
                blockStart = floored
                blockEnd = floored.addingTimeInterval(5 * 3600)
                totalTok = ev.totalTokens
                weightedTok = ev.weightedTokens
                cost = PricingTable.costUSD(for: ev)
            }
        }
        flush()
        return blocks
    }

    /// 计算当前 5 小时窗口的加权用量与重置时间
    public static func activeFiveHourUsage(blocks: [SessionBlock], now: Date) -> (weightedTokens: Int, resetsAt: Date?) {
        guard let last = blocks.last, now < last.end else { return (0, nil) }
        return (last.weightedTokens, last.end)
    }

    public static func summarizeCodex(
        events: [UsageEvent],
        latestRateLimit: CodexRateLimitSample?,
        installed: Bool,
        parseErrors: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ProviderUsageSummary {
        var fiveHour: QuotaWindow?
        var weekly: QuotaWindow?

        if let rl = latestRateLimit {
            if let p = rl.primary {
                let activePercent = (p.resetsAt.map { $0 > now } ?? true) ? p.usedPercent : 0
                let reset = (p.resetsAt.map { $0 > now } ?? false) ? p.resetsAt : nil
                fiveHour = QuotaWindow(kind: .fiveHour, usedPercent: activePercent, resetsAt: reset, source: .official)
            }
            if let s = rl.secondary {
                let activePercent = (s.resetsAt.map { $0 > now } ?? true) ? s.usedPercent : 0
                let reset = (s.resetsAt.map { $0 > now } ?? false) ? s.resetsAt : nil
                weekly = QuotaWindow(kind: .weekly, usedPercent: activePercent, resetsAt: reset, source: .official)
            }
        }

        return buildSummary(
            provider: .codex,
            installed: installed,
            planLabel: latestRateLimit?.planType,
            events: events,
            fiveHour: fiveHour,
            weekly: weekly,
            fiveHourLimitForBurnRate: nil,
            parseErrors: parseErrors,
            now: now,
            calendar: calendar
        )
    }

    public static func summarizeClaude(
        events: [UsageEvent],
        plan: ClaudePlan,
        custom5hLimit: Int,
        officialQuota: (fiveHour: QuotaWindow?, weekly: QuotaWindow?)?,
        installed: Bool,
        parseErrors: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ProviderUsageSummary {
        let limit5h = plan.fiveHourLimit(custom: custom5hLimit)
        let limitWeek = plan.weeklyLimit(custom: custom5hLimit)
        return summarizeBlockEstimated(
            provider: .claudeCode,
            events: events,
            planLabel: plan.displayName,
            limit5h: limit5h,
            limitWeek: limitWeek,
            officialQuota: officialQuota,
            installed: installed,
            parseErrors: parseErrors,
            now: now,
            calendar: calendar
        )
    }

    public static func summarizeAntigravity(
        events: [UsageEvent],
        plan: AntigravityPlan,
        custom5hLimit: Int,
        installed: Bool,
        parseErrors: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ProviderUsageSummary {
        let limit5h = plan.fiveHourLimit(custom: custom5hLimit)
        let limitWeek = plan.weeklyLimit(custom: custom5hLimit)
        return summarizeBlockEstimated(
            provider: .antigravity,
            events: events,
            planLabel: plan.displayName,
            limit5h: limit5h,
            limitWeek: limitWeek,
            officialQuota: nil,
            installed: installed,
            parseErrors: parseErrors,
            now: now,
            calendar: calendar
        )
    }

    public static func summarizeDomestic(
        provider: AIProviderID,
        events: [UsageEvent],
        plan: DomesticAgentPlan,
        custom5hLimit: Int,
        installed: Bool,
        parseErrors: Int,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ProviderUsageSummary {
        let limit5h = plan.fiveHourLimit(custom: custom5hLimit)
        let limitWeek = plan.weeklyLimit(custom: custom5hLimit)
        return summarizeBlockEstimated(
            provider: provider,
            events: events,
            planLabel: plan.displayName,
            limit5h: limit5h,
            limitWeek: limitWeek,
            officialQuota: nil,
            installed: installed,
            parseErrors: parseErrors,
            now: now,
            calendar: calendar
        )
    }

    private static func summarizeBlockEstimated(
        provider: AIProviderID,
        events: [UsageEvent],
        planLabel: String,
        limit5h: Int,
        limitWeek: Int,
        officialQuota: (fiveHour: QuotaWindow?, weekly: QuotaWindow?)?,
        installed: Bool,
        parseErrors: Int,
        now: Date,
        calendar: Calendar
    ) -> ProviderUsageSummary {
        let blocks = buildFiveHourBlocks(events: events, calendar: calendar)
        let active5h = activeFiveHourUsage(blocks: blocks, now: now)

        let estimated5h = QuotaWindow(
            kind: .fiveHour,
            usedPercent: Double(active5h.weightedTokens) / Double(limit5h) * 100.0,
            resetsAt: active5h.resetsAt,
            source: .estimated
        )

        let weekStart = now.addingTimeInterval(-7 * 86400)
        let weekWeighted = events.filter { $0.timestamp >= weekStart && $0.timestamp <= now }
            .reduce(0) { $0 + $1.weightedTokens }
        let estimatedWeek = QuotaWindow(
            kind: .weekly,
            usedPercent: Double(weekWeighted) / Double(limitWeek) * 100.0,
            resetsAt: nil,
            source: .estimated
        )

        return buildSummary(
            provider: provider,
            installed: installed,
            planLabel: planLabel,
            events: events,
            fiveHour: officialQuota?.fiveHour ?? estimated5h,
            weekly: officialQuota?.weekly ?? estimatedWeek,
            fiveHourLimitForBurnRate: limit5h,
            parseErrors: parseErrors,
            now: now,
            calendar: calendar
        )
    }

    // MARK: - 公共统计汇总

    private static func buildSummary(
        provider: AIProviderID,
        installed: Bool,
        planLabel: String?,
        events: [UsageEvent],
        fiveHour: QuotaWindow?,
        weekly: QuotaWindow?,
        fiveHourLimitForBurnRate: Int?,
        parseErrors: Int,
        now: Date,
        calendar: Calendar
    ) -> ProviderUsageSummary {
        let startOfToday = calendar.startOfDay(for: now)
        let weekAgo = now.addingTimeInterval(-7 * 86400)
        let monthAgo = now.addingTimeInterval(-30 * 86400)
        let thirtyMinAgo = now.addingTimeInterval(-30 * 60)

        var todayTok = 0, weekTok = 0, monthTok = 0
        var todayCost = 0.0, weekCost = 0.0, monthCost = 0.0
        var burnTok = 0, burnWeighted = 0
        var modelAgg: [String: (Int, Double)] = [:]
        var projAgg: [String: (Int, Double)] = [:]

        // 最近 24 小时每小时桶
        let currentHour = floorToHour(now, calendar: calendar)
        var hourBuckets: [Date: (Int, Double)] = [:]
        for h in 0..<24 {
            let bucketDate = currentHour.addingTimeInterval(TimeInterval(-h * 3600))
            hourBuckets[bucketDate] = (0, 0)
        }
        let earliest24h = currentHour.addingTimeInterval(-23 * 3600)

        for ev in events where ev.timestamp <= now {
            let tok = ev.totalTokens
            let cost = PricingTable.costUSD(for: ev)

            if ev.timestamp >= startOfToday { todayTok += tok; todayCost += cost }
            if ev.timestamp >= weekAgo {
                weekTok += tok; weekCost += cost
                let mPrev = modelAgg[ev.model] ?? (0, 0)
                modelAgg[ev.model] = (mPrev.0 + tok, mPrev.1 + cost)
                if let p = ev.project, !p.isEmpty {
                    let pPrev = projAgg[p] ?? (0, 0)
                    projAgg[p] = (pPrev.0 + tok, pPrev.1 + cost)
                }
            }
            if ev.timestamp >= monthAgo { monthTok += tok; monthCost += cost }
            if ev.timestamp >= thirtyMinAgo {
                burnTok += tok
                burnWeighted += ev.weightedTokens
            }
            if ev.timestamp >= earliest24h {
                let h = floorToHour(ev.timestamp, calendar: calendar)
                if let prev = hourBuckets[h] {
                    hourBuckets[h] = (prev.0 + tok, prev.1 + cost)
                }
            }
        }

        let burnRate = Double(burnTok) / 30.0
        let weightedPerMin = Double(burnWeighted) / 30.0

        // 预计耗尽时间：若当前速率在重置前会用完 100%，则返回剩余秒数
        var exhaustion: TimeInterval?
        if let fh = fiveHour, fh.usedPercent < 100, fh.usedPercent > 0 {
            if let limit = fiveHourLimitForBurnRate, weightedPerMin > 0 {
                let remainingWeighted = Double(limit) * (1.0 - fh.usedPercent / 100.0)
                let secs = (remainingWeighted / weightedPerMin) * 60.0
                if fh.resetsAt.map({ now.addingTimeInterval(secs) < $0 }) ?? true {
                    exhaustion = secs
                }
            } else if let resetsAt = fh.resetsAt, burnRate > 0 {
                // Codex 官方模式无绝对上限，结合已用百分比与最近块时长做粗略估算
                let elapsed = max(60.0, 5 * 3600 - resetsAt.timeIntervalSince(now))
                let pctPerSec = fh.usedPercent / elapsed
                if pctPerSec > 0 {
                    let secs = (100.0 - fh.usedPercent) / pctPerSec
                    if now.addingTimeInterval(secs) < resetsAt { exhaustion = secs }
                }
            }
        }

        let byModel = modelAgg
            .map { ModelBreakdown(model: $0.key, tokens: $0.value.0, costUSD: $0.value.1) }
            .sorted { $0.tokens > $1.tokens }
            .prefix(6)
            .map { $0 }

        let byProject = projAgg
            .map { ProjectBreakdown(project: $0.key, tokens: $0.value.0, costUSD: $0.value.1) }
            .sorted { $0.tokens > $1.tokens }
            .prefix(6)
            .map { $0 }

        let hourly24 = hourBuckets
            .map { HourlyBucket(hourStart: $0.key, tokens: $0.value.0, costUSD: $0.value.1) }
            .sorted { $0.hourStart < $1.hourStart }

        return ProviderUsageSummary(
            provider: provider,
            installed: installed,
            planLabel: planLabel,
            fiveHour: fiveHour,
            weekly: weekly,
            todayTokens: todayTok,
            weekTokens: weekTok,
            monthTokens: monthTok,
            todayCostUSD: todayCost,
            weekCostUSD: weekCost,
            monthCostUSD: monthCost,
            burnRateTokensPerMin: burnRate,
            estimatedExhaustion: exhaustion,
            byModel: byModel,
            byProject: byProject,
            hourly24: hourly24,
            lastUpdated: now,
            parseErrors: parseErrors
        )
    }

    static func floorToHour(_ date: Date, calendar: Calendar) -> Date {
        let comps = calendar.dateComponents([.year, .month, .day, .hour], from: date)
        return calendar.date(from: comps) ?? date
    }
}
