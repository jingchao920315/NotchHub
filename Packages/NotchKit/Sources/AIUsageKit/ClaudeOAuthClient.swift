import Foundation
import Security

// MARK: - Claude 官方非公开 OAuth 额度接口（默认关闭，用户显式开启时才读取 Keychain 并请求）

public enum ClaudeOAuthClient {
    private static let keychainService = "Claude Code-credentials"
    private static let usageURL = URL(string: "https://api.anthropic.com/api/oauth/usage")!

    public static func fetchQuota() async -> (fiveHour: QuotaWindow?, weekly: QuotaWindow?)? {
        guard let token = readAccessToken() else { return nil }
        var req = URLRequest(url: usageURL, timeoutInterval: 10)
        req.httpMethod = "GET"
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        req.setValue("application/json", forHTTPHeaderField: "Accept")

        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              let http = resp as? HTTPURLResponse,
              (200...299).contains(http.statusCode),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }

        let five = parseWindow(json["five_hour"] as? [String: Any], kind: .fiveHour)
        let week = parseWindow(json["seven_day"] as? [String: Any], kind: .weekly)
        guard five != nil || week != nil else { return nil }
        return (five, week)
    }

    static func parseWindow(_ dict: [String: Any]?, kind: QuotaWindow.Kind) -> QuotaWindow? {
        guard let dict, let raw = (dict["utilization"] as? NSNumber)?.doubleValue else { return nil }
        // API 可能返回 0...1 小数或 0...100 百分比
        let percent = raw <= 1.0 && raw > 0 ? raw * 100.0 : raw
        let reset = (dict["resets_at"] as? String).flatMap(DateParser.parseISO8601)
        return QuotaWindow(kind: kind, usedPercent: percent, resetsAt: reset, source: .official)
    }

    private static func readAccessToken() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data,
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let oauth = obj["claudeAiOauth"] as? [String: Any],
           let token = oauth["accessToken"] as? String, !token.isEmpty {
            return token
        }
        if let token = obj["accessToken"] as? String, !token.isEmpty {
            return token
        }
        return nil
    }
}
