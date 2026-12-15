import Foundation
import Observation

// MARK: - 隐私优先的匿名活跃遥测客户端（对齐 status-trio/docs/privacy-telemetry.md）

public struct TelemetryPayload: Codable, Equatable, Sendable {
    public let schema_version: Int
    public let app_id: String
    public let install_id: String
    public let app_version: String
    public let app_build: String?
    public let os_name: String
    public let os_version: String
    public let arch: String
    public let distribution: String
    public let os_language: String?
    public let app_language: String
    public let icon_location: String

    public init(
        schema_version: Int = 1,
        app_id: String = "notchhub",
        install_id: String,
        app_version: String,
        app_build: String?,
        os_name: String = "macOS",
        os_version: String,
        arch: String,
        distribution: String = "direct",
        os_language: String?,
        app_language: String = "zh-Hans",
        icon_location: String
    ) {
        self.schema_version = schema_version
        self.app_id = app_id
        self.install_id = install_id
        self.app_version = app_version
        self.app_build = app_build
        self.os_name = os_name
        self.os_version = os_version
        self.arch = arch
        self.distribution = distribution
        self.os_language = os_language
        self.app_language = app_language
        self.icon_location = icon_location
    }
}

@MainActor
@Observable
public final class TelemetryService {
    nonisolated public static let minSuccessInterval: TimeInterval = 20 * 3600
    nonisolated public static let failureCooldown: TimeInterval = 6 * 3600
    public static let checkCycleInterval: TimeInterval = 6 * 3600
    public static let requestTimeout: TimeInterval = 2.5

    public private(set) var isSending = false
    public private(set) var lastAttemptSummary: String?

    private var timer: Timer?
    private let session: URLSession

    public init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let cfg = URLSessionConfiguration.ephemeral
            cfg.timeoutIntervalForRequest = Self.requestTimeout
            cfg.timeoutIntervalForResource = Self.requestTimeout
            cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
            self.session = URLSession(configuration: cfg)
        }
    }

    /// 仅携带生产标记的非 Debug 构建允许上报，开发/测试构建一律拦截
    public static var isEligibleProductionBuild: Bool {
        #if DEBUG
        return false
        #else
        return (Bundle.main.object(forInfoDictionaryKey: "NotchHubTelemetryProduction") as? Bool) == true
        #endif
    }

    nonisolated public static func shouldSend(
        consent: TelemetryConsent,
        isEligible: Bool,
        lastSentAt: Date?,
        lastFailedAt: Date?,
        now: Date = Date()
    ) -> Bool {
        guard consent == .enabled, isEligible else { return false }
        if let lastSentAt, now.timeIntervalSince(lastSentAt) < minSuccessInterval {
            return false
        }
        if let lastFailedAt, now.timeIntervalSince(lastFailedAt) < failureCooldown {
            return false
        }
        return true
    }

    nonisolated public static func normalizeLanguageTag(_ raw: String?) -> String? {
        guard let raw = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return nil
        }
        let lower = raw.lowercased()
        if lower.hasPrefix("zh-hans") || lower == "zh_cn" || lower == "zh-cn" || lower == "zh-sg" {
            return "zh-Hans"
        }
        if lower.hasPrefix("zh-hant") || lower == "zh_tw" || lower == "zh-tw" || lower == "zh-hk" || lower == "zh-mo" {
            return "zh-Hant"
        }
        if lower.hasPrefix("pt-br") || lower == "pt_br" {
            return "pt-BR"
        }
        let first = raw.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? raw
        let clean = first.trimmingCharacters(in: .whitespacesAndNewlines)
        return clean.isEmpty ? nil : String(clean.prefix(16))
    }

    nonisolated public static func iconLocationValue(for placement: DisplayPlacement) -> String {
        switch placement {
        case .menuBarOnly: "menuBar"
        case .dockOnly: "dock"
        case .both: "both"
        }
    }

    nonisolated public static func currentArch() -> String {
        #if arch(arm64)
        return "arm64"
        #elseif arch(x86_64)
        return "x86_64"
        #else
        return "arm64"
        #endif
    }

    public static func buildPayload(from config: AppConfig, bundle: Bundle = .main) -> TelemetryPayload {
        let ver = (bundle.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String) ?? "1.0.0"
        let build = bundle.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        let osVer = ProcessInfo.processInfo.operatingSystemVersion
        let osVersionText = "\(osVer.majorVersion).\(osVer.minorVersion)"
        let osLang = normalizeLanguageTag(Locale.preferredLanguages.first)

        return TelemetryPayload(
            install_id: config.telemetryInstallID,
            app_version: ver,
            app_build: build,
            os_version: osVersionText,
            arch: currentArch(),
            distribution: "direct",
            os_language: osLang,
            app_language: "zh-Hans",
            icon_location: iconLocationValue(for: config.iconPlacement)
        )
    }

    public func start(store: MetricsStore) {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: Self.checkCycleInterval, repeats: true) { [weak self, weak store] _ in
            Task { @MainActor [weak self, weak store] in
                guard let self, let store else { return }
                await self.sendIfNeeded(store: store)
            }
        }
        triggerCheckIfNeeded(store: store)
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    public func triggerCheckIfNeeded(store: MetricsStore) {
        Task { @MainActor in
            await sendIfNeeded(store: store)
        }
    }

    public func sendIfNeeded(store: MetricsStore, now: Date = Date()) async {
        guard !isSending else { return }
        guard Self.shouldSend(
            consent: store.config.telemetryConsent,
            isEligible: Self.isEligibleProductionBuild,
            lastSentAt: store.config.telemetryLastSentAt,
            lastFailedAt: store.config.telemetryLastFailedAt,
            now: now
        ) else {
            return
        }

        let base = store.config.serviceBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        guard let url = URL(string: "\(base)/v1/ping") else { return }

        isSending = true
        defer { isSending = false }

        let payload = Self.buildPayload(from: store.config)
        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: Self.requestTimeout)
        req.httpMethod = "POST"
        req.setValue("application/json; charset=utf-8", forHTTPHeaderField: "Content-Type")
        req.httpBody = try? JSONEncoder().encode(payload)

        do {
            let (_, resp) = try await session.data(for: req)
            if let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) {
                store.config.telemetryLastSentAt = Date()
                store.config.telemetryLastFailedAt = nil
                lastAttemptSummary = "已发送"
            } else {
                store.config.telemetryLastFailedAt = Date()
                lastAttemptSummary = "服务端响应异常，已进入 6 小时冷却"
            }
        } catch {
            store.config.telemetryLastFailedAt = Date()
            lastAttemptSummary = "网络不可达，已进入 6 小时冷却"
        }
    }
}
