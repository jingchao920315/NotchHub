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
    /// 内置单价表（按前缀/关键字匹配，大小写不敏感；越具体越靠前）
    private static let rules: [(keyword: String, price: ModelPrice)] = [
        ("claude-opus", ModelPrice(input: 15.0, output: 75.0, cacheWrite: 18.75, cacheRead: 1.5)),
        ("claude-sonnet", ModelPrice(input: 3.0, output: 15.0, cacheWrite: 3.75, cacheRead: 0.3)),
        ("claude-haiku", ModelPrice(input: 0.8, output: 4.0, cacheWrite: 1.0, cacheRead: 0.08)),
        ("gpt-6", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        ("gpt-5", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        ("gpt-4", ModelPrice(input: 2.5, output: 10.0, cacheWrite: 0.0, cacheRead: 1.25)),
        ("o3", ModelPrice(input: 2.0, output: 8.0, cacheWrite: 0.0, cacheRead: 0.5)),
        ("o4", ModelPrice(input: 1.1, output: 4.4, cacheWrite: 0.0, cacheRead: 0.275)),
        ("codex", ModelPrice(input: 2.5, output: 15.0, cacheWrite: 0.0, cacheRead: 0.25)),
        // 国内主流大模型估算单价（折算美元 / 百万 token）
        ("deepseek-r1", ModelPrice(input: 0.55, output: 2.19, cacheWrite: 0.0, cacheRead: 0.14)),
        ("deepseek-reasoner", ModelPrice(input: 0.55, output: 2.19, cacheWrite: 0.0, cacheRead: 0.14)),
        ("deepseek-v3", ModelPrice(input: 0.27, output: 1.10, cacheWrite: 0.0, cacheRead: 0.07)),
        ("deepseek-chat", ModelPrice(input: 0.27, output: 1.10, cacheWrite: 0.0, cacheRead: 0.07)),
        ("deepseek-flash", ModelPrice(input: 0.14, output: 0.55, cacheWrite: 0.0, cacheRead: 0.04)),
        ("deepseek", ModelPrice(input: 0.28, output: 1.10, cacheWrite: 0.0, cacheRead: 0.07)),
        ("qwen4-max", ModelPrice(input: 1.20, output: 4.80, cacheWrite: 0.0, cacheRead: 0.30)),
        ("qwen-max", ModelPrice(input: 1.20, output: 4.80, cacheWrite: 0.0, cacheRead: 0.30)),
        ("qwen3-coder", ModelPrice(input: 0.40, output: 1.60, cacheWrite: 0.0, cacheRead: 0.10)),
        ("qwen-coder", ModelPrice(input: 0.35, output: 1.40, cacheWrite: 0.0, cacheRead: 0.09)),
        ("qwen-plus", ModelPrice(input: 0.25, output: 1.00, cacheWrite: 0.0, cacheRead: 0.06)),
        ("qwen-turbo", ModelPrice(input: 0.05, output: 0.20, cacheWrite: 0.0, cacheRead: 0.01)),
        ("qwq", ModelPrice(input: 0.35, output: 1.40, cacheWrite: 0.0, cacheRead: 0.09)),
        ("qwen", ModelPrice(input: 0.30, output: 1.20, cacheWrite: 0.0, cacheRead: 0.08)),
        ("kimi-k3", ModelPrice(input: 0.80, output: 3.20, cacheWrite: 0.0, cacheRead: 0.20)),
        ("kimi-k2", ModelPrice(input: 0.60, output: 2.50, cacheWrite: 0.0, cacheRead: 0.15)),
        ("kimi", ModelPrice(input: 0.60, output: 2.50, cacheWrite: 0.0, cacheRead: 0.15)),
        ("moonshot", ModelPrice(input: 0.60, output: 2.50, cacheWrite: 0.0, cacheRead: 0.15)),
        ("glm-4.6", ModelPrice(input: 0.70, output: 2.80, cacheWrite: 0.0, cacheRead: 0.18)),
        ("glm-4.5", ModelPrice(input: 0.55, output: 2.20, cacheWrite: 0.0, cacheRead: 0.14)),
        ("glm-4", ModelPrice(input: 0.45, output: 1.80, cacheWrite: 0.0, cacheRead: 0.11)),
        ("zai", ModelPrice(input: 0.50, output: 2.00, cacheWrite: 0.0, cacheRead: 0.12)),
        ("pony-alpha", ModelPrice(input: 0.45, output: 1.80, cacheWrite: 0.0, cacheRead: 0.11)),
        ("codegeex", ModelPrice(input: 0.25, output: 1.00, cacheWrite: 0.0, cacheRead: 0.06)),
        ("doubao", ModelPrice(input: 0.28, output: 1.10, cacheWrite: 0.0, cacheRead: 0.07)),
        ("seed", ModelPrice(input: 0.30, output: 1.20, cacheWrite: 0.0, cacheRead: 0.08)),
        ("minimax", ModelPrice(input: 0.30, output: 1.20, cacheWrite: 0.0, cacheRead: 0.08)),
        ("abab", ModelPrice(input: 0.30, output: 1.20, cacheWrite: 0.0, cacheRead: 0.08)),
        ("hunyuan", ModelPrice(input: 0.40, output: 1.60, cacheWrite: 0.0, cacheRead: 0.10)),
        ("step", ModelPrice(input: 0.45, output: 1.80, cacheWrite: 0.0, cacheRead: 0.11)),
        ("ernie", ModelPrice(input: 0.35, output: 1.40, cacheWrite: 0.0, cacheRead: 0.09)),
        ("wenxin", ModelPrice(input: 0.35, output: 1.40, cacheWrite: 0.0, cacheRead: 0.09)),
        // Gemini 系列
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
