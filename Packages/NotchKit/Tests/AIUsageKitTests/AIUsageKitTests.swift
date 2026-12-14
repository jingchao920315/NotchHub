import Testing
import Foundation
@testable import AIUsageKit

@Suite struct AIUsageKitTests {
    @Test func codexIncrementalAndRateLimit() throws {
        let url = try #require(Bundle.module.url(forResource: "codex_sample", withExtension: "jsonl", subdirectory: "Fixtures"))
        let parsed = CodexParser.parseFile(at: url)
        #expect(parsed.parseErrors == 0)
        // 第一条 10500，第二条增量 5300，第三条重复 total_token_usage 增量为 0 被过滤
        #expect(parsed.events.count == 2)
        #expect(parsed.events[0].input == 4000)      // 10000 - 6000
        #expect(parsed.events[0].cacheRead == 6000)
        #expect(parsed.events[0].output == 500)
        #expect(parsed.events[0].totalTokens == 10500)
        #expect(parsed.events[1].totalTokens == 5300)
        #expect(parsed.events[0].model == "gpt-6.2-sol")
        #expect(parsed.events[0].project == "NotchHub")

        // rate_limits 为 null 的后续行不能覆盖前面的官方额度
        let rl = try #require(parsed.codexRateLimit)
        #expect(rl.primary?.usedPercent == 12.5)
        #expect(rl.secondary?.usedPercent == 4.0)
        #expect(rl.planType == "team")

        // 窗口未重置时保持 12.5%，已过期重置后归零
        let activeNow = Date(timeIntervalSince1970: 1797250000)
        let activeSummary = QuotaAggregator.summarizeCodex(
            events: parsed.events, latestRateLimit: rl, installed: true, parseErrors: 0, now: activeNow
        )
        #expect(activeSummary.fiveHour?.usedPercent == 12.5)
        #expect(activeSummary.fiveHour?.source == .official)

        let expiredNow = Date(timeIntervalSince1970: 1797254000)
        let expiredSummary = QuotaAggregator.summarizeCodex(
            events: parsed.events, latestRateLimit: rl, installed: true, parseErrors: 0, now: expiredNow
        )
        #expect(expiredSummary.fiveHour?.usedPercent == 0)
    }

    @Test func claudeDedupAndSyntheticSkip() throws {
        let url = try #require(Bundle.module.url(forResource: "claude_sample", withExtension: "jsonl", subdirectory: "Fixtures"))
        let parsed = ClaudeParser.parseFile(at: url)
        #expect(parsed.parseErrors == 0)
        // <synthetic> 被跳过，剩余 msg_1 两条流式记录 + msg_2 一条
        #expect(parsed.events.count == 3)
        let deduped = ClaudeParser.deduplicate(parsed.events)
        #expect(deduped.count == 2)
        // 去重后保留 output_tokens == 600 的最终记录
        #expect(deduped[0].output == 600)
        #expect(deduped[0].reasoning == 150)
        #expect(deduped[0].project == "AppA")
        #expect(deduped[1].project == "AppB")
    }

    @Test func fiveHourBlockSplittingAndCost() throws {
        let url = try #require(Bundle.module.url(forResource: "claude_sample", withExtension: "jsonl", subdirectory: "Fixtures"))
        let deduped = ClaudeParser.deduplicate(ClaudeParser.parseFile(at: url).events)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!

        // 02:15 (向下取整 02:00 ~ 07:00) 和 08:10 (08:00 ~ 13:00) 应切分为 2 个 5h 块
        let blocks = QuotaAggregator.buildFiveHourBlocks(events: deduped, calendar: cal)
        #expect(blocks.count == 2)
        #expect(blocks[0].totalTokens == 8600)
        #expect(blocks[1].totalTokens == 15200)

        let now = deduped[1].timestamp.addingTimeInterval(60) // 08:11
        let summary = QuotaAggregator.summarizeClaude(
            events: deduped,
            plan: .pro,
            custom5hLimit: 7_000_000,
            officialQuota: nil,
            installed: true,
            parseErrors: 0,
            now: now,
            calendar: cal
        )
        #expect(summary.fiveHour?.source == .estimated)
        #expect((summary.fiveHour?.usedPercent ?? 0) > 0)
        #expect(summary.todayTokens == 23800)
        #expect(summary.todayCostUSD > 0)
        #expect(summary.byModel.count == 2)
        #expect(summary.byProject.count == 2)
    }

    @Test func antigravityParsingAndQuota() throws {
        let url = try #require(Bundle.module.url(forResource: "antigravity_sample", withExtension: "jsonl", subdirectory: "Fixtures"))
        let parsed = AntigravityParser.parseFile(at: url)
        #expect(parsed.parseErrors == 0)
        #expect(parsed.events.count == 2)
        #expect(parsed.events[0].model == "gemini-4-hydrogen-high")
        #expect(parsed.events[0].totalTokens == 16600)
        #expect(parsed.events[1].totalTokens == 18400)

        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(secondsFromGMT: 0)!
        let now = parsed.events[1].timestamp.addingTimeInterval(60)
        let summary = QuotaAggregator.summarizeAntigravity(
            events: parsed.events,
            plan: .pro,
            custom5hLimit: 20_000_000,
            installed: true,
            parseErrors: 0,
            now: now,
            calendar: cal
        )
        #expect(summary.todayTokens == 35000)
        #expect(summary.todayCostUSD > 0)
        #expect((summary.fiveHour?.usedPercent ?? 0) > 0)
        #expect(summary.byModel.count == 2)
    }

    @Test func liveLocalDirectoriesSmoke() async {
        let monitor = AIUsageMonitor()
        let snap = await monitor.refresh(config: AIUsageConfig(claudeUseOfficialOAuth: false))
        #expect(snap.todayTokens >= 0)
        #expect(snap.todayCostUSD >= 0)
        if let agy = snap.antigravitySummary, agy.installed {
            print("[AI探测] Antigravity 今日 \(TokenFormat.compact(agy.todayTokens)) 周 \(TokenFormat.compact(agy.weekTokens)) 5h=\(String(format: "%.2f", agy.fiveHour?.usedPercent ?? -1))% 费用=\(TokenFormat.usd(agy.todayCostUSD)) err=\(agy.parseErrors)")
        }
        if let codex = snap.codexSummary, codex.installed {
            print("[AI探测] Codex 今日 \(TokenFormat.compact(codex.todayTokens)) 周 \(TokenFormat.compact(codex.weekTokens)) 5h=\(codex.fiveHour?.usedPercent ?? -1)% 周=\(codex.weekly?.usedPercent ?? -1)% err=\(codex.parseErrors)")
        }
        if let claude = snap.claudeSummary, claude.installed {
            print("[AI探测] Claude 今日 \(TokenFormat.compact(claude.todayTokens)) 周 \(TokenFormat.compact(claude.weekTokens)) 5h=\(String(format: "%.2f", claude.fiveHour?.usedPercent ?? -1))% err=\(claude.parseErrors)")
        }
    }
}
