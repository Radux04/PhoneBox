import Foundation

/// AI quotas. Codex: the last reading in its local session logs. Claude: Anthropic's usage endpoint with Claude Code's own
/// sign-in, only while switched on. The token is read, never refreshed, stored or logged, and goes to api.anthropic.com only.
final class Quotas: NSObject, URLSessionTaskDelegate {
    private let lock = NSLock()
    private var claude: [String: Any]?, nextClaude = Date.distantPast, busy = false
    private var codex: (data: [String: Any]?, at: Date) = (nil, .distantPast)
    private lazy var session = URLSession(configuration: .ephemeral, delegate: self, delegateQueue: nil)
    static var claudeOn: Bool { UserDefaults.standard.bool(forKey: "claudeQuota") }

    // the token must not follow a redirect anywhere
    func urlSession(_ s: URLSession, task: URLSessionTask, willPerformHTTPRedirection r: HTTPURLResponse, newRequest: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) { completionHandler(nil) }

    func snapshot() -> [String: Any] {
        lock.lock()
        if !Self.claudeOn { claude = nil; nextClaude = .distantPast }
        let due = Self.claudeOn && !busy && Date() >= nextClaude
        if due { busy = true }
        let codexDue = Date().timeIntervalSince(codex.at) > 60
        if codexDue { codex.at = Date() }
        lock.unlock()
        if due { DispatchQueue.global().async { self.fetchClaude() } }
        if codexDue { let read = Self.readCodex(); lock.lock(); codex.data = read; lock.unlock() }
        lock.lock(); defer { lock.unlock() }
        return ["providers": [claude, codex.data].compactMap { $0 }, "overview": NSNull()]
    }

    private func finish(_ limits: [[String: Any]]?, _ plan: String, _ error: String?, wait: TimeInterval) {
        lock.lock(); defer { lock.unlock() }
        busy = false
        nextClaude = Date().addingTimeInterval(wait)
        guard Self.claudeOn else { claude = nil; return }
        var p = claude ?? ["id": "claude", "name": "Claude", "limits": [Any](), "source": "local"]
        p["plan"] = plan
        p["error"] = error ?? NSNull() as Any
        if let limits { p["limits"] = limits; p["updatedAt"] = Int(Date().timeIntervalSince1970 * 1000) }
        claude = p
    }

    private func fetchClaude() {
        let file = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/.credentials.json")
        func signIn(_ data: Data?) -> [String: Any]? {
            guard let data, let o = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["claudeAiOauth"] as? [String: Any], o["accessToken"] is String else { return nil }
            if let e = (o["expiresAt"] as? NSNumber)?.doubleValue, e / 1000 - Date().timeIntervalSince1970 < 60 { return nil }
            return o
        }
        let found = signIn(try? Data(contentsOf: file))
            ?? signIn((try? run("/usr/bin/security", ["find-generic-password", "-s", "Claude Code-credentials", "-w"], timeout: 60)).map { Data($0.utf8) })
        guard let found, let token = found["accessToken"] as? String else { return finish(nil, "Claude", "Not signed in to Claude Code, or its token expired", wait: 60) }
        let plan = (found["subscriptionType"] as? String)?.capitalized ?? "Claude"
        var req = URLRequest(url: URL(string: "https://api.anthropic.com/api/oauth/usage")!, timeoutInterval: 15)
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        req.setValue("oauth-2025-04-20", forHTTPHeaderField: "anthropic-beta")
        session.dataTask(with: req) { data, response, _ in
            guard let r = response as? HTTPURLResponse else { return self.finish(nil, plan, "Could not reach Anthropic", wait: 60) }
            if r.statusCode == 429 || r.statusCode == 503 {
                return self.finish(nil, plan, nil, wait: max(300, min(3600, Double(r.value(forHTTPHeaderField: "Retry-After") ?? "") ?? 300)))
            }
            guard r.statusCode == 200, let data, let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                return self.finish(nil, plan, "Could not fetch quota (HTTP \(r.statusCode))", wait: 1800)
            }
            let limits = Self.claudeLimits(root)
            self.finish(limits.isEmpty ? nil : limits, plan, limits.isEmpty ? "Unrecognized quota reply" : nil, wait: limits.isEmpty ? 900 : 180)
        }.resume()
    }

    private static func millis(_ iso: Any?) -> Any {
        guard let s = iso as? String else { return NSNull() }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let d = f.date(from: s) ?? ISO8601DateFormatter().date(from: s.replacing(#/\.\d+/#, with: ""))
        return d.map { Int($0.timeIntervalSince1970 * 1000) as Any } ?? NSNull()
    }
    private static func limit(_ label: String, _ percent: Any?, _ resets: Any, _ window: Int?, _ severity: String = "normal") -> [String: Any] {
        ["label": label, "percent": (percent as? NSNumber)?.doubleValue ?? 0, "resetsAt": resets, "windowSec": window ?? NSNull() as Any, "severity": severity]
    }
    static func claudeLimits(_ root: [String: Any]) -> [[String: Any]] {
        let list = (root["limits"] as? [[String: Any]] ?? []).map { l -> [String: Any] in
            let kind = l["kind"] as? String, model = ((l["scope"] as? [String: Any])?["model"] as? [String: Any])?["display_name"] as? String
            let (label, window): (String, Int?) = switch kind {
            case "session": ("5-hour session", 18000)
            case "weekly_all": ("Weekly", 604_800)
            case "weekly_scoped": ("Weekly · \(model ?? "model")", 604_800)
            default: (kind ?? "Limit", nil)
            }
            return limit(label, l["percent"], millis(l["resets_at"]), window, l["severity"] as? String ?? "normal")
        }
        if !list.isEmpty { return list }
        return [("five_hour", "5-hour session", 18000), ("seven_day", "Weekly", 604_800)].compactMap { key, label, window in
            (root[key] as? [String: Any]).map { limit(label, $0["utilization"], millis($0["resets_at"]), window) }
        }
    }

    private static func readCodex() -> [String: Any]? {
        let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex/sessions")
        guard let walk = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.contentModificationDateKey]) else { return nil }
        let files = walk.compactMap { $0 as? URL }.filter { $0.pathExtension == "jsonl" }
            .map { ($0, (try? $0.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast) }.sorted { $0.1 > $1.1 }
        for (url, date) in files.prefix(5) {
            guard let f = try? FileHandle(forReadingFrom: url) else { continue }
            defer { try? f.close() }
            let size = (try? f.seekToEnd()) ?? 0
            try? f.seek(toOffset: size > 524_288 ? size - 524_288 : 0)
            let text = String(decoding: (try? f.readToEnd()) ?? Data(), as: UTF8.self)
            if let p = codexProvider(text, updated: date) { return p }
        }
        return nil
    }
    static func codexProvider(_ text: String, updated: Date) -> [String: Any]? {
        for line in text.split(separator: "\n").reversed() where line.contains("\"rate_limits\"") {
            guard let o = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  let rl = (o["payload"] as? [String: Any])?["rate_limits"] as? [String: Any] else { continue }
            let limits = ["primary", "secondary"].compactMap { key -> [String: Any]? in
                guard let w = rl[key] as? [String: Any] else { return nil }
                let mins = (w["window_minutes"] as? NSNumber)?.intValue ?? 0
                let label = mins == 300 ? "5-hour session" : mins == 10080 ? "Weekly" : "\(mins / 60) h"
                let reset = (w["resets_at"] as? NSNumber).map { $0.intValue * 1000 }
                // the log is as old as the last Codex run: a window that has reset since starts from 0
                let passed = reset.map { Double($0) < Date().timeIntervalSince1970 * 1000 } ?? false
                return limit(label, passed ? 0 : w["used_percent"], passed ? NSNull() : reset ?? NSNull() as Any, mins > 0 ? mins * 60 : nil)
            }
            if limits.isEmpty { continue }
            return ["id": "codex", "name": "Codex", "plan": (rl["plan_type"] as? String)?.capitalized ?? "Codex", "limits": limits,
                    "updatedAt": Int(updated.timeIntervalSince1970 * 1000), "source": "local", "error": NSNull()]
        }
        return nil
    }
}
