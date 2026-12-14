import Foundation

// MARK: - 模型单价估算（美元 / 百万 token）

public struct ModelPrice: Sendable, Equatable {
    public let inputPerMillion: Double
    public let outputPerMillion: Double
    public let cacheWritePerMillion: Double
    public let cacheReadPerMillion: Double

    public init(input: Double, output: Double, cacheWrite: Double, cacheRead: Double) {
        self.inputPerMillion = input
        self.outputPerMillion = output
        self.cacheWritePerMillion = cacheWrite
        self.cacheReadPerMillion = cacheRead
    }
}

public enum PricingTable {
    /// 内置单价表（按前缀/关键字匹配，大小写不敏感）
    private static let rules: [(keyword: String, price: ModelPrice)] = [
        ("claude-opus", ModelPrice(input: 15.0, output: 75.0, cacheWrite: 18.75, cacheRead: 1.5)),
        ("claude-sonnet", ModelPrice(input: 3.0, output: 15.0, cacheWrite: 3.75, cacheRead: 0.3)),
        ("claude-haiku", ModelPrice(input: 0.8, output: 4.0, cacheWrite: 1.0, cacheRead: 0.08)),
        ("gpt-6", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        ("gpt-5", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        ("gpt-4", ModelPrice(input: 2.5, output: 10.0, cacheWrite: 0.0, cacheRead: 1.25)),
        ("o3", ModelPrice(input: 2.0, output: 8.0, cacheWrite: 0.0, cacheRead: 0.5)),
        ("o4", ModelPrice(input: 1.1, output: 4.4, cacheWrite: 0.0, cacheRead: 0.275)),
        ("kimi", ModelPrice(input: 0.6, output: 2.5, cacheWrite: 0.0, cacheRead: 0.15)),
        ("codex", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        ("gemini-4-neon", ModelPrice(input: 1.25, output: 10.0, cacheWrite: 0.0, cacheRead: 0.31)),
        ("gemini-3-pro", ModelPrice(input: 1.25, output: 10.0, cacheWrite: 0.0, cacheRead: 0.31)),
        ("gemini-2.5-pro", ModelPrice(input: 1.25, output: 10.0, cacheWrite: 0.0, cacheRead: 0.31)),
        ("gemini-4-hydrogen", ModelPrice(input: 0.30, output: 2.50, cacheWrite: 0.0, cacheRead: 0.075)),
        ("gemini-2.5-flash", ModelPrice(input: 0.30, output: 2.50, cacheWrite: 0.0, cacheRead: 0.075)),
        ("gemini-flash", ModelPrice(input: 0.30, output: 2.50, cacheWrite: 0.0, cacheRead: 0.075)),
        ("gemini", ModelPrice(input: 1.0, output: 6.0, cacheWrite: 0.0, cacheRead: 0.25)),
    ]

    private static let fallback = ModelPrice(input: 3.0, output: 15.0, cacheWrite: 3.75, cacheRead: 0.3)

    public static func price(for model: String) -> ModelPrice {
        let lower = model.lowercased()
        for rule in rules where lower.contains(rule.keyword) {
            return rule.price
        }
        return fallback
    }

    public static func costUSD(for event: UsageEvent) -> Double {
        let p = price(for: event.model)
        let m = 1_000_000.0
        return Double(event.input) / m * p.inputPerMillion
            + Double(event.output) / m * p.outputPerMillion
            + Double(event.cacheWrite) / m * p.cacheWritePerMillion
            + Double(event.cacheRead) / m * p.cacheReadPerMillion
    }
}
