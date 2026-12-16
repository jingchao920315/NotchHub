import AppKit
import CryptoKit
import Foundation
import Observation

// MARK: - 语义版本号比较、自动/手动检查更新与原子升级安装

public struct SemanticVersion: Comparable, Equatable, Sendable {
    public let major: Int
    public let minor: Int
    public let patch: Int

    public init?(_ raw: String) {
        var cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if cleaned.lowercased().hasPrefix("v") {
            cleaned.removeFirst()
        }
        if let dashIdx = cleaned.firstIndex(of: "-") {
            cleaned = String(cleaned[..<dashIdx])
        }
        let parts = cleaned.split(separator: ".").map(String.init)
        guard !parts.isEmpty, parts.count <= 3 else { return nil }
        var nums: [Int] = []
        for p in parts {
            guard let v = Int(p), v >= 0 else { return nil }
            nums.append(v)
        }
        while nums.count < 3 { nums.append(0) }
        self.major = nums[0]
        self.minor = nums[1]
        self.patch = nums[2]
    }

    public static func < (lhs: SemanticVersion, rhs: SemanticVersion) -> Bool {
        if lhs.major != rhs.major { return lhs.major < rhs.major }
        if lhs.minor != rhs.minor { return lhs.minor < rhs.minor }
        return lhs.patch < rhs.patch
    }

    public static func isNewer(
        remoteVersion: String,
        remoteBuild: String?,
        currentVersion: String,
        currentBuild: String?
    ) -> Bool {
        guard let remote = SemanticVersion(remoteVersion),
              let current = SemanticVersion(currentVersion) else {
            return remoteVersion != currentVersion
        }
        if remote != current {
            return remote > current
        }
        if let rBuild = remoteBuild.flatMap(Int.init),
           let cBuild = currentBuild.flatMap(Int.init) {
            return rBuild > cBuild
        }
        return false
    }
}

public struct ReleaseManifest: Codable, Equatable, Sendable {
    public let app_id: String
    public let version: String
    public let build: String
    public let release_notes: String
    public let published_at: String
    public let min_macos_version: String
    public let filename: String
    public let size_bytes: Int64
    public let sha256: String
    public let download_url: String
}

public enum UpdateState: Equatable, Sendable {
    case idle
    case checking
    case upToDate(currentVersion: String)
    case available(ReleaseManifest)
    case downloading(manifest: ReleaseManifest, progress: Double, receivedBytes: Int64, totalBytes: Int64, bytesPerSecond: Double)
    case verifying(ReleaseManifest)
    case installing(ReleaseManifest)
    case completedPrompt(message: String)
    case failed(message: String)
}

@MainActor
@Observable
public final class UpdateManager {
    private let store: MetricsStore
    public let currentVersion: String
    public let currentBuild: String

    public private(set) var state: UpdateState = .idle
    public private(set) var availableRelease: ReleaseManifest?
    public var onNewVersionDiscovered: ((ReleaseManifest) -> Void)?

    private var timer: Timer?
    private var downloadDelegate: DownloadProgressDelegate?

    public init(
        store: MetricsStore,
        currentVersion: String? = nil,
        currentBuild: String? = nil
    ) {
        self.store = store
        self.currentVersion = currentVersion
            ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String)
            ?? "1.0.0"
        self.currentBuild = currentBuild
            ?? (Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String)
            ?? "100"
    }

    public var isBusy: Bool {
        switch state {
        case .checking, .downloading, .verifying, .installing:
            return true
        default:
            return false
        }
    }

    public var hasVisibleUpdateBanner: Bool {
        switch state {
        case .downloading, .verifying, .installing, .completedPrompt, .failed:
            return availableRelease != nil || matchesInstallState
        case .available(let manifest):
            return manifest.version != store.config.skippedUpdateVersion
        default:
            return false
        }
    }

    private var matchesInstallState: Bool {
        switch state {
        case .completedPrompt, .failed:
            return true
        default:
            return false
        }
    }

    public func start() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 12 * 3600, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.store.config.autoCheckUpdates else { return }
                await self.checkForUpdates(manual: false)
            }
        }
        if store.config.autoCheckUpdates {
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) { [weak self] in
                Task { @MainActor [weak self] in
                    guard let self, self.store.config.autoCheckUpdates else { return }
                    await self.checkForUpdates(manual: false)
                }
            }
        }
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    public func checkForUpdatesNow(manual: Bool = true) {
        Task { @MainActor in
            await checkForUpdates(manual: manual)
        }
    }

    public func checkForUpdates(manual: Bool) async {
        guard !isBusy else { return }
        let base = store.config.serviceBaseURL.trimmingCharacters(in: CharacterSet(charactersIn: "/ "))
        guard let url = URL(string: "\(base)/v1/update/latest") else {
            if manual {
                state = .failed(message: "更新服务地址无效：\(store.config.serviceBaseURL)")
            }
            return
        }

        if manual {
            state = .checking
        }

        var req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10.0)
        req.httpMethod = "GET"

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse else {
                if manual { state = .failed(message: "未收到有效响应") }
                return
            }
            store.config.updateLastCheckedAt = Date()

            if http.statusCode == 404 {
                availableRelease = nil
                state = manual ? .upToDate(currentVersion: currentVersion) : .idle
                return
            }

            guard (200..<300).contains(http.statusCode) else {
                if manual {
                    state = .failed(message: "检查更新失败（HTTP \(http.statusCode)）")
                }
                return
            }

            let manifest = try JSONDecoder().decode(ReleaseManifest.self, from: data)
            let newer = SemanticVersion.isNewer(
                remoteVersion: manifest.version,
                remoteBuild: manifest.build,
                currentVersion: currentVersion,
                currentBuild: currentBuild
            )

            if newer {
                if manual {
                    // 手动检查时清除此版本忽略标记，方便用户再次主动升级
                    if store.config.skippedUpdateVersion == manifest.version {
                        store.config.skippedUpdateVersion = nil
                    }
                }
                let previousVersion = availableRelease?.version
                availableRelease = manifest
                state = .available(manifest)
                if !manual,
                   previousVersion != manifest.version,
                   manifest.version != store.config.skippedUpdateVersion {
                    onNewVersionDiscovered?(manifest)
                }
            } else {
                availableRelease = nil
                state = manual ? .upToDate(currentVersion: currentVersion) : .idle
            }
        } catch {
            if manual {
                state = .failed(message: "检查更新失败：\(error.localizedDescription)")
            }
        }
    }

    public func skipAvailableVersion() {
        guard let version = availableRelease?.version else { return }
        store.config.skippedUpdateVersion = version
        state = .idle
    }

    /// 清除「已是最新 / 已完成」等一次性提示态，让顶栏按钮回到可再次检查的空闲态
    public func clearTransientState() {
        switch state {
        case .upToDate, .completedPrompt:
            state = .idle
        default:
            break
        }
    }

    public func downloadAndInstallLatest() {
        Task { @MainActor in
            await performDownloadAndInstall()
        }
    }

    public func performDownloadAndInstall() async {
        guard !isBusy else { return }
        guard let manifest = availableRelease else {
            await checkForUpdates(manual: true)
            return
        }
        guard let url = URL(string: manifest.download_url) else {
            state = .failed(message: "下载地址无效")
            return
        }

        let cacheBase = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let updateDir = cacheBase.appendingPathComponent("NotchHub/Updates", isDirectory: true)
        try? FileManager.default.createDirectory(at: updateDir, withIntermediateDirectories: true)

        // 清理缓存中的历史安装包，仅保留即将下载的最新版
        if let oldFiles = try? FileManager.default.contentsOfDirectory(at: updateDir, includingPropertiesForKeys: nil) {
            for item in oldFiles {
                try? FileManager.default.removeItem(at: item)
            }
        }

        let destURL = updateDir.appendingPathComponent(manifest.filename)
        state = .downloading(manifest: manifest, progress: 0, receivedBytes: 0, totalBytes: manifest.size_bytes, bytesPerSecond: 0)

        do {
            let downloadedTempURL = try await downloadFile(from: url) { [weak self] received, total, speed in
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    let expected = total > 0 ? total : max(1, manifest.size_bytes)
                    let pct = min(1.0, max(0.0, Double(received) / Double(expected)))
                    self.state = .downloading(
                        manifest: manifest,
                        progress: pct,
                        receivedBytes: received,
                        totalBytes: expected,
                        bytesPerSecond: speed
                    )
                }
            }

            try? FileManager.default.removeItem(at: destURL)
            try FileManager.default.moveItem(at: downloadedTempURL, to: destURL)

            state = .verifying(manifest)
            let actualSHA = try Self.sha256Hex(of: destURL)
            guard actualSHA.lowercased() == manifest.sha256.lowercased() else {
                try? FileManager.default.removeItem(at: destURL)
                state = .failed(message: "安装包 SHA256 校验失败，已自动清理损坏文件")
                return
            }

            state = .installing(manifest)
            try installVerifiedPackage(at: destURL, manifest: manifest, workDir: updateDir)
        } catch {
            state = .failed(message: "下载或安装失败：\(error.localizedDescription)")
        }
    }

    private func downloadFile(
        from url: URL,
        onProgress: @escaping @Sendable (Int64, Int64, Double) -> Void
    ) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let delegate = DownloadProgressDelegate(onProgress: onProgress) { result in
                Task { @MainActor [weak self] in
                    self?.downloadDelegate = nil
                }
                continuation.resume(with: result)
            }
            self.downloadDelegate = delegate
            let cfg = URLSessionConfiguration.ephemeral
            cfg.requestCachePolicy = .reloadIgnoringLocalCacheData
            cfg.timeoutIntervalForResource = 600
            let session = URLSession(configuration: cfg, delegate: delegate, delegateQueue: nil)
            let req = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 60)
            let task = session.downloadTask(with: req)
            task.resume()
        }
    }

    private func installVerifiedPackage(at packageURL: URL, manifest: ReleaseManifest, workDir: URL) throws {
        let ext = packageURL.pathExtension.lowercased()
        let currentAppURL = Bundle.main.bundleURL

        guard ext == "zip" else {
            NSWorkspace.shared.activateFileViewerSelecting([packageURL])
            state = .completedPrompt(message: "已下载并校验 \(manifest.filename)，请在访达中打开并拖入「应用程序」完成覆盖升级。")
            return
        }

        let extractDir = workDir.appendingPathComponent("extracted-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: extractDir, withIntermediateDirectories: true)

        let unzip = Process()
        unzip.executableURL = URL(fileURLWithPath: "/usr/bin/ditto")
        unzip.arguments = ["-x", "-k", packageURL.path, extractDir.path]
        try unzip.run()
        unzip.waitUntilExit()
        guard unzip.terminationStatus == 0 else {
            throw NSError(domain: "NotchHubUpdater", code: 1, userInfo: [NSLocalizedDescriptionKey: "解压升级包失败"])
        }

        let extractedApp = findAppBundle(in: extractDir)
        guard let newAppURL = extractedApp else {
            throw NSError(domain: "NotchHubUpdater", code: 2, userInfo: [NSLocalizedDescriptionKey: "安装包内未找到 NotchHub.app"])
        }

        // 若当前为可写目录的正式 .app 包（例如 /Applications/NotchHub.app），执行无缝原地替换并重启
        let parentDir = currentAppURL.deletingLastPathComponent()
        if currentAppURL.pathExtension == "app",
           FileManager.default.isWritableFile(atPath: parentDir.path) {
            store.flushConfigSave()

            let pid = ProcessInfo.processInfo.processIdentifier
            let scriptURL = URL(fileURLWithPath: NSTemporaryDirectory())
                .appendingPathComponent("notchhub-updater-\(UUID().uuidString).sh")
            let script = """
            #!/usr/bin/env bash
            set -euo pipefail
            TARGET_APP=\(shellQuote(currentAppURL.path))
            NEW_APP=\(shellQuote(newAppURL.path))
            CLEANUP_DIR=\(shellQuote(workDir.path))
            for _ in $(seq 1 60); do
              if ! kill -0 \(pid) 2>/dev/null; then
                break
              fi
              sleep 0.2
            done
            rm -rf "$TARGET_APP"
            /usr/bin/ditto "$NEW_APP" "$TARGET_APP"
            /usr/bin/xattr -cr "$TARGET_APP" 2>/dev/null || true
            /usr/bin/open -n "$TARGET_APP"
            rm -rf "$CLEANUP_DIR" "$0"
            """
            try script.write(to: scriptURL, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: scriptURL.path)

            let runner = Process()
            runner.executableURL = URL(fileURLWithPath: "/bin/bash")
            runner.arguments = [scriptURL.path]
            try runner.run()

            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                NSApp.terminate(nil)
            }
        } else {
            NSWorkspace.shared.activateFileViewerSelecting([newAppURL])
            state = .completedPrompt(message: "新版本 v\(manifest.version) 已校验并解压，请将 NotchHub.app 移入「应用程序」覆盖。")
        }
    }

    private func findAppBundle(in root: URL) -> URL? {
        let direct = root.appendingPathComponent("NotchHub.app")
        if FileManager.default.fileExists(atPath: direct.path) { return direct }
        guard let items = try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil) else {
            return nil
        }
        return items.first { $0.pathExtension.lowercased() == "app" }
    }

    private func shellQuote(_ path: String) -> String {
        "'" + path.replacingOccurrences(of: "'", with: "'\"'\"'") + "'"
    }

    public static func sha256Hex(of fileURL: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data = try handle.read(upToCount: 256 * 1024) ?? Data()
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }
}

private final class DownloadProgressDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let onProgress: @Sendable (Int64, Int64, Double) -> Void
    private var completion: (@Sendable (Result<URL, Error>) -> Void)?
    private let lock = NSLock()
    private let startTime = CFAbsoluteTimeGetCurrent()
    private var lastSampleTime = CFAbsoluteTimeGetCurrent()
    private var lastSampleBytes: Int64 = 0
    private var smoothedSpeed: Double = 0

    init(
        onProgress: @escaping @Sendable (Int64, Int64, Double) -> Void,
        completion: @escaping @Sendable (Result<URL, Error>) -> Void
    ) {
        self.onProgress = onProgress
        self.completion = completion
    }

    private func finish(with result: Result<URL, Error>) {
        lock.lock()
        let cb = completion
        completion = nil
        lock.unlock()
        cb?(result)
    }

    func urlSession(
        _ session: URLSession,
        downloadTask: URLSessionDownloadTask,
        didWriteData bytesWritten: Int64,
        totalBytesWritten: Int64,
        totalBytesExpectedToWrite: Int64
    ) {
        let now = CFAbsoluteTimeGetCurrent()
        lock.lock()
        let dt = now - lastSampleTime
        if dt >= 0.25 {
            let deltaBytes = max(0, totalBytesWritten - lastSampleBytes)
            let instant = Double(deltaBytes) / dt
            smoothedSpeed = smoothedSpeed == 0 ? instant : (smoothedSpeed * 0.6 + instant * 0.4)
            lastSampleTime = now
            lastSampleBytes = totalBytesWritten
        } else if smoothedSpeed == 0 {
            let elapsed = max(0.05, now - startTime)
            smoothedSpeed = Double(totalBytesWritten) / elapsed
        }
        let speed = smoothedSpeed
        lock.unlock()
        onProgress(totalBytesWritten, totalBytesExpectedToWrite, speed)
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let stableTemp = URL(fileURLWithPath: NSTemporaryDirectory())
            .appendingPathComponent("notchhub-dl-\(UUID().uuidString).tmp")
        do {
            try? FileManager.default.removeItem(at: stableTemp)
            try FileManager.default.copyItem(at: location, to: stableTemp)
            finish(with: .success(stableTemp))
        } catch {
            finish(with: .failure(error))
        }
        session.finishTasksAndInvalidate()
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error {
            finish(with: .failure(error))
            session.finishTasksAndInvalidate()
        }
    }
}
