import AppKit
import Foundation

private struct QuotaWindow {
    let usedPercent: Double
    let resetsAt: Date

    var remainingPercent: Int {
        Int(max(0, 100 - usedPercent).rounded())
    }
}

private struct QuotaSnapshot {
    let primary: QuotaWindow
    let secondary: QuotaWindow
    let sourceFile: URL
    let fileModifiedAt: Date
}

private enum SnapshotError: LocalizedError {
    case noSessionFiles
    case noQuotaEvent

    var errorDescription: String? {
        switch self {
        case .noSessionFiles:
            return "未找到 Codex 会话日志。"
        case .noQuotaEvent:
            return "最新会话里还没有额度事件。"
        }
    }
}

private final class CodexQuotaReader {
    private struct CandidateFile {
        let url: URL
        let modifiedAt: Date
    }

    private let fileManager = FileManager.default
    private let roots: [URL]

    init(homeDirectory: URL = FileManager.default.homeDirectoryForCurrentUser) {
        self.roots = [
            homeDirectory.appendingPathComponent(".codex/sessions", isDirectory: true),
            homeDirectory.appendingPathComponent(".codex/sessions.new", isDirectory: true),
        ]
    }

    func loadSnapshot() throws -> QuotaSnapshot {
        let candidates = sessionFilesSortedByModifiedAt()
        guard !candidates.isEmpty else {
            throw SnapshotError.noSessionFiles
        }

        for candidate in candidates {
            if let snapshot = try parseSnapshot(from: candidate) {
                return snapshot
            }
        }

        throw SnapshotError.noQuotaEvent
    }

    private func sessionFilesSortedByModifiedAt() -> [CandidateFile] {
        var files: [CandidateFile] = []

        for root in roots where fileManager.fileExists(atPath: root.path) {
            let enumerator = fileManager.enumerator(
                at: root,
                includingPropertiesForKeys: [.isRegularFileKey, .contentModificationDateKey],
                options: [.skipsHiddenFiles]
            )

            while let element = enumerator?.nextObject() as? URL {
                guard element.pathExtension == "jsonl" else {
                    continue
                }

                let values = try? element.resourceValues(forKeys: [.isRegularFileKey, .contentModificationDateKey])
                guard values?.isRegularFile == true else {
                    continue
                }

                files.append(
                    CandidateFile(
                        url: element,
                        modifiedAt: values?.contentModificationDate ?? .distantPast
                    )
                )
            }
        }

        return files.sorted { $0.modifiedAt > $1.modifiedAt }
    }

    private func parseSnapshot(from candidate: CandidateFile) throws -> QuotaSnapshot? {
        let tail = try readTail(of: candidate.url, maxBytes: 1_000_000)

        for rawLine in tail.split(whereSeparator: \.isNewline).reversed() {
            guard let data = String(rawLine).data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let payload = object["payload"] as? [String: Any],
                  let payloadType = payload["type"] as? String,
                  payloadType == "token_count",
                  let rateLimits = payload["rate_limits"] as? [String: Any],
                  isCodexRateLimit(rateLimits["limit_id"] as? String),
                  let primary = makeWindow(from: rateLimits["primary"] as? [String: Any]),
                  let secondary = makeWindow(from: rateLimits["secondary"] as? [String: Any]) else {
                continue
            }

            return QuotaSnapshot(
                primary: primary,
                secondary: secondary,
                sourceFile: candidate.url,
                fileModifiedAt: candidate.modifiedAt
            )
        }

        return nil
    }

    private func isCodexRateLimit(_ limitID: String?) -> Bool {
        guard let limitID, !limitID.isEmpty else {
            return true
        }

        return limitID == "codex"
    }

    private func makeWindow(from object: [String: Any]?) -> QuotaWindow? {
        guard let object,
              let usedPercent = doubleValue(object["used_percent"]),
              let resetsAt = doubleValue(object["resets_at"]) else {
            return nil
        }

        return QuotaWindow(
            usedPercent: usedPercent,
            resetsAt: Date(timeIntervalSince1970: resetsAt)
        )
    }

    private func doubleValue(_ value: Any?) -> Double? {
        if let number = value as? Double {
            return number
        }
        if let number = value as? Int {
            return Double(number)
        }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        return nil
    }

    private func readTail(of fileURL: URL, maxBytes: Int) throws -> String {
        let handle = try FileHandle(forReadingFrom: fileURL)
        defer {
            try? handle.close()
        }

        let fileSize = try handle.seekToEnd()
        let startOffset = fileSize > UInt64(maxBytes) ? fileSize - UInt64(maxBytes) : 0
        try handle.seek(toOffset: startOffset)

        var text = String(decoding: handle.readDataToEndOfFile(), as: UTF8.self)
        if startOffset > 0, let newline = text.firstIndex(of: "\n") {
            text = String(text[text.index(after: newline)...])
        }

        return text
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let quotaReader = CodexQuotaReader()
    private let refreshQueue = DispatchQueue(label: "dev.codex-usage-menu.refresh", qos: .utility)
    private var timer: Timer?
    private var lastSnapshot: QuotaSnapshot?
    private var lastError: String?
    private var isRefreshing = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem.button?.title = "--@-- --@--"
        statusItem.button?.toolTip = "Codex 菜单栏启动中"
        rebuildMenu(snapshot: nil, errorMessage: "正在加载额度信息…")
        refresh(nil)

        timer = Timer.scheduledTimer(timeInterval: 60, target: self, selector: #selector(refresh(_:)), userInfo: nil, repeats: true)
        RunLoop.main.add(timer!, forMode: .common)
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
    }

    @objc private func refresh(_ sender: Any?) {
        guard !isRefreshing else {
            return
        }

        isRefreshing = true
        let previousSnapshot = lastSnapshot
        let previousError = lastError

        refreshQueue.async {
            var snapshot = previousSnapshot
            var errorMessage = previousError

            do {
                snapshot = try self.quotaReader.loadSnapshot()
                errorMessage = nil
            } catch {
                errorMessage = error.localizedDescription
            }

            DispatchQueue.main.async {
                self.lastSnapshot = snapshot
                self.lastError = errorMessage

                if let snapshot {
                    self.updateStatusTitle(with: snapshot)
                } else if let errorMessage {
                    self.updateErrorTitle(errorMessage)
                }

                self.rebuildMenu(snapshot: snapshot, errorMessage: errorMessage)
                self.isRefreshing = false
            }
        }
    }

    @objc private func openSourceFile(_ sender: Any?) {
        guard let sourceFile = lastSnapshot?.sourceFile else {
            return
        }

        NSWorkspace.shared.activateFileViewerSelecting([sourceFile])
    }

    @objc private func openCodexFolder(_ sender: Any?) {
        let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex", isDirectory: true)
        NSWorkspace.shared.open(url)
    }

    @objc private func quitApp(_ sender: Any?) {
        NSApp.terminate(nil)
    }

    private func updateStatusTitle(with snapshot: QuotaSnapshot) {
        let title = "\(compactLabel(for: snapshot.primary, kind: .fiveHours)) \(compactLabel(for: snapshot.secondary, kind: .sevenDays))"
        statusItem.button?.title = title
        statusItem.button?.toolTip = tooltip(for: snapshot)
    }

    private func updateErrorTitle(_ message: String) {
        statusItem.button?.title = "--@-- --@--"
        statusItem.button?.toolTip = message
    }

    private func rebuildMenu(snapshot: QuotaSnapshot?, errorMessage: String?) {
        let menu = NSMenu()

        if let snapshot {
            menu.addItem(disabledItem(compactLabel(for: snapshot.primary, kind: .fiveHours)))
            menu.addItem(disabledItem(compactLabel(for: snapshot.secondary, kind: .sevenDays)))
            menu.addItem(disabledItem("日志: \(snapshot.sourceFile.lastPathComponent)"))
        } else {
            menu.addItem(disabledItem("--@--"))
            menu.addItem(disabledItem("--@--"))
        }

        if let errorMessage {
            menu.addItem(.separator())
            menu.addItem(disabledItem("额度错误: \(trimText(errorMessage, max: 80))"))
        }

        menu.addItem(.separator())
        menu.addItem(actionItem("立即刷新", action: #selector(refresh(_:))))
        menu.addItem(actionItem("打开当前日志文件", action: #selector(openSourceFile(_:)), enabled: snapshot != nil))
        menu.addItem(actionItem("打开 ~/.codex", action: #selector(openCodexFolder(_:))))
        menu.addItem(.separator())
        menu.addItem(actionItem("退出 Codex Quota Menu", action: #selector(quitApp(_:))))

        statusItem.menu = menu
    }

    private func compactLabel(for window: QuotaWindow, kind: WindowKind) -> String {
        switch kind {
        case .fiveHours:
            return "\(window.remainingPercent)%@\(compactTimeString(window.resetsAt))"
        case .sevenDays:
            return "\(window.remainingPercent)%@\(compactDateString(window.resetsAt))"
        }
    }

    private func tooltip(for snapshot: QuotaSnapshot) -> String {
        [
            compactLabel(for: snapshot.primary, kind: .fiveHours),
            compactLabel(for: snapshot.secondary, kind: .sevenDays),
            "来源: \(snapshot.sourceFile.path)",
            "更新时间: \(fullTimeString(snapshot.fileModifiedAt))",
            "下次自动刷新: 1 分钟",
        ].joined(separator: "\n")
    }

    private func actionItem(_ title: String, action: Selector, enabled: Bool = true) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        item.isEnabled = enabled
        return item
    }

    private func disabledItem(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func compactTimeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.timeZone = .current

        if Calendar.current.isDateInToday(date) {
            formatter.dateFormat = "HH:mm"
        } else {
            formatter.dateFormat = "MM/dd-HH:mm"
        }

        return formatter.string(from: date)
    }

    private func compactDateString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.timeZone = .current
        formatter.dateFormat = "MM/dd"
        return formatter.string(from: date)
    }

    private func fullTimeString(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale.current
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }

    private func trimText(_ text: String, max: Int) -> String {
        let normalized = text
            .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard normalized.count > max else {
            return normalized
        }

        return "\(normalized.prefix(max - 1))…"
    }

    private enum WindowKind {
        case fiveHours
        case sevenDays
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
