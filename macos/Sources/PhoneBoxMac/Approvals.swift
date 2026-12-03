import Foundation

/// Claude Code permission prompts waiting for Allow / Deny from the phone. No answer means no decision: Claude Code asks
/// in its own window as usual.
final class Approvals {
    final class Pending {
        let card: [String: Any], done = DispatchSemaphore(value: 0)
        var decision: String?, closed = false
        init(_ card: [String: Any]) { self.card = card }
    }
    private let lock = NSLock(), push: Push
    private var pending: [String: Pending] = [:]
    var phoneConnected: () -> Bool = { false }
    static let timeout = 90

    init(push: Push) { self.push = push }
    private static var now: Int { Int(Date().timeIntervalSince1970 * 1000) }

    var snapshot: [String: Any] {
        lock.lock(); defer { lock.unlock() }
        let now = Self.now
        let items = pending.values.map(\.card).filter { ($0["expiresAt"] as! Int) > now }.sorted { ($0["createdAt"] as! Int) < ($1["createdAt"] as! Int) }
        return ["items": items, "now": now]
    }

    func decide(_ id: String, _ decision: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let p = pending[id], !p.closed, (p.card["expiresAt"] as! Int) > Self.now else { return false }
        let question = p.card["kind"] as? String == "question"
        guard question ? decision == "skip" : ["allow", "deny"].contains(decision) else { return false }
        p.decision = question ? nil : decision
        close(p)
        return true
    }
    private func close(_ p: Pending) { p.closed = true; p.done.signal() }

    /// Claude Code went on without the phone. With a tool and detail only the card of that request, otherwise all of the session's.
    func withdraw(session: String, tool: String? = nil, detail: String? = nil) {
        lock.lock(); defer { lock.unlock() }
        for p in pending.values where !p.closed && p.card["session"] as? String == session {
            if let tool, p.card["tool"] as? String != tool || p.card["detail"] as? String != detail { continue }
            close(p)
        }
    }

    /// One hook call. Blocks until there is an answer, the time is up or `gone` says the hook ended; the result is what the hook prints.
    func handle(_ input: [String: Any], gone: () -> Bool) -> Data {
        let session = input["session_id"] as? String ?? ""
        let tool = input["tool_name"] as? String ?? "a tool", ti = input["tool_input"] as? [String: Any] ?? [:]
        switch input["hook_event_name"] as? String {
        case "PermissionRequest": break
        case "PostToolUse": if !session.isEmpty { withdraw(session: session, tool: Self.title(tool), detail: Self.detail(tool, ti)) }; return Data()
        case "Stop", "UserPromptSubmit": if !session.isEmpty { withdraw(session: session) }; return Data()
        default: return Data()
        }
        // what the phone cannot show whole is decided on the computer
        guard UserDefaults.standard.bool(forKey: "approvals"), phoneConnected(), let detail = Self.detail(tool, ti) else { return Data() }
        let question = tool == "AskUserQuestion", cwd = input["cwd"] as? String ?? "", now = Self.now, id = randomToken(9)
        var card: [String: Any] = ["id": id, "source": "Claude Code", "session": session, "project": (cwd as NSString).lastPathComponent,
                                   "cwd": String(cwd.suffix(1000)), "tool": Self.title(tool), "detail": detail, "createdAt": now,
                                   "expiresAt": now + Self.timeout * 1000, "kind": question ? "question" : "permission",
                                   "custom": false, "always": false, "reply": false, "highRisk": !question && Self.highRisk(tool)]
        if let d = ti["description"] as? String { card["description"] = String(d.prefix(500)) }
        let p = Pending(card)
        lock.lock(); pending[id] = p; lock.unlock()
        _ = push.emit("approval", ["id": id])
        let end = DispatchTime.now() + .seconds(Self.timeout)
        while p.done.wait(timeout: .now() + .milliseconds(500)) == .timedOut && DispatchTime.now() < end && !gone() {}
        lock.lock()
        p.closed = true // a decision that loses the race from here on is refused
        let decision = p.decision
        pending[id] = nil
        lock.unlock()
        _ = push.emit("approval-done", ["id": id])
        // the switch may have been turned off meanwhile
        guard let decision, UserDefaults.standard.bool(forKey: "approvals") else { return Data() }
        let d: [String: Any] = decision == "allow" ? ["behavior": "allow"] : ["behavior": "deny", "message": "Denied from the PhoneBox panel."]
        return (try? JSONSerialization.data(withJSONObject: ["hookSpecificOutput": ["hookEventName": "PermissionRequest", "decision": d]])) ?? Data()
    }

    /// Only the known read-only tools are low risk; this list may only shrink what needs a second tap when it is certain.
    static func highRisk(_ tool: String) -> Bool { !["Read", "Glob", "Grep", "LS", "WebFetch", "WebSearch", "TodoWrite", "AskUserQuestion"].contains(tool) }

    static func title(_ tool: String) -> String {
        switch tool {
        case "Bash": "Run a command"
        case "Edit", "MultiEdit": "Edit a file"
        case "Write": "Write a file"
        case "WebFetch": "Fetch a web page"
        case "WebSearch": "Search the web"
        case "Read": "Read a file"
        case "AskUserQuestion": "Claude has a question"
        default: "Use " + tool
        }
    }
    /// The whole input in readable form, or nil when it is too long to show without cutting.
    static func detail(_ tool: String, _ ti: [String: Any]) -> String? {
        var text: String?
        switch tool {
        // Bash may also carry flags such as run_in_background or a sandbox override: then everything is shown as JSON
        case "Bash" where Set(ti.keys).isSubset(of: ["command", "description", "timeout"]): text = ti["command"] as? String
        case "Read": text = ti["file_path"] as? String
        case "WebSearch": text = ti["query"] as? String
        case "Write": if let f = ti["file_path"] as? String, let c = ti["content"] as? String { text = f + "\n\n" + c }
        case "AskUserQuestion":
            text = (ti["questions"] as? [[String: Any]])?.map { q in
                ([q["question"] as? String ?? ""] + (q["options"] as? [[String: Any]] ?? []).map { "  • " + ($0["label"] as? String ?? "") }).joined(separator: "\n")
            }.joined(separator: "\n\n")
        default: break
        }
        let s = text ?? (try? JSONSerialization.data(withJSONObject: ti, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])).map { String(decoding: $0, as: UTF8.self) }
        return s.flatMap { $0.count <= 3000 ? $0 : nil }
    }
}

/// The hook's side channel: a Unix socket in the owner-only folder, so no other user and no web page can reach it.
/// A request is a 4-byte length and the hook's JSON; the answer is what the hook prints.
enum HookSocket {
    private static let path = Paths.dir.appendingPathComponent("hook.sock").path

    private static func withAddress<T>(_ body: (UnsafePointer<sockaddr>, socklen_t) -> T) -> T? {
        var a = sockaddr_un()
        a.sun_family = sa_family_t(AF_UNIX)
        let bytes = Array(path.utf8)
        guard bytes.count < MemoryLayout.size(ofValue: a.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: bytes) }
        return withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { body($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
    }
    private static func readExactly(_ fd: Int32, _ count: Int) -> Data? {
        var data = Data(), buffer = [UInt8](repeating: 0, count: 64 * 1024)
        while data.count < count {
            let n = read(fd, &buffer, min(buffer.count, count - data.count))
            if n <= 0 { return nil }
            data.append(buffer, count: n)
        }
        return data
    }
    private static func writeAll(_ fd: Int32, _ data: Data) -> Bool {
        var rest = data
        while !rest.isEmpty {
            let n = rest.withUnsafeBytes { write(fd, $0.baseAddress, $0.count) }
            if n <= 0 { return false }
            rest = Data(rest.dropFirst(n))
        }
        return true
    }

    static func serve(_ approvals: Approvals) throws {
        signal(SIGPIPE, SIG_IGN)
        unlink(path)
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0, withAddress({ bind(fd, $0, $1) }) == 0, chmod(path, 0o600) == 0, listen(fd, 16) == 0 else { throw Failure("hook socket: \(errno)") }
        let slots = DispatchSemaphore(value: 16)
        Thread.detachNewThread {
            while true {
                let c = accept(fd, nil, nil)
                if c < 0 { if errno == EINTR || errno == ECONNABORTED { continue }; usleep(200_000); continue }
                guard slots.wait(timeout: .now()) == .success else { close(c); continue }
                Thread.detachNewThread {
                    defer { close(c); slots.signal() }
                    var limit = timeval(tv_sec: 5, tv_usec: 0)
                    setsockopt(c, SOL_SOCKET, SO_RCVTIMEO, &limit, socklen_t(MemoryLayout<timeval>.size))
                    guard let head = readExactly(c, 4) else { return }
                    let length = head.reduce(0) { $0 << 8 | Int($1) }
                    guard length <= 4 * 1024 * 1024, let body = readExactly(c, length),
                          let input = try? JSONSerialization.jsonObject(with: body) as? [String: Any] else { return }
                    let out = approvals.handle(input) { // the hook ended: answered or denied in the terminal
                        var b: UInt8 = 0
                        let n = recv(c, &b, 1, MSG_PEEK | MSG_DONTWAIT)
                        return n == 0 || (n < 0 && errno != EAGAIN && errno != EINTR)
                    }
                    _ = writeAll(c, out)
                }
            }
        }
    }

    /// "PhoneBoxMac --hook". Always exits 0 and prints only a decision: any problem leaves the prompt to Claude Code.
    static func client() {
        signal(SIGPIPE, SIG_IGN)
        let input = FileHandle.standardInput.readDataToEndOfFile()
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0, withAddress({ connect(fd, $0, $1) }) == 0, let n = UInt32(exactly: input.count) else { return }
        let head = Data([UInt8(n >> 24), UInt8(n >> 16 & 255), UInt8(n >> 8 & 255), UInt8(n & 255)])
        guard writeAll(fd, head + input) else { return }
        while let chunk = readSome(fd) { FileHandle.standardOutput.write(chunk) }
    }
    private static func readSome(_ fd: Int32) -> Data? {
        var buffer = [UInt8](repeating: 0, count: 4096)
        let n = read(fd, &buffer, buffer.count)
        return n > 0 ? Data(buffer[..<n]) : nil
    }
}

/// Adds or removes the hooks in ~/.claude/settings.json, keeping everything else and an owner-only backup.
enum ClaudeHook {
    static let settings = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json").resolvingSymlinksInPath()
    private static let marker = "/PhoneBoxMac' --hook"
    private static let events = ["PermissionRequest", "PostToolUse", "Stop", "UserPromptSubmit"]
    static var command: String { "'" + (Bundle.main.executablePath ?? "").replacingOccurrences(of: "'", with: "'\\''") + "' --hook || exit 0" }

    static func edit(_ root: [String: Any], install: Bool) throws -> [String: Any] {
        var root = root
        if let h = root["hooks"], !(h is [String: Any]) { throw Failure("\"hooks\" in settings.json non è un oggetto") }
        var hooks = root["hooks"] as? [String: Any] ?? [:]
        for event in events {
            if let g = hooks[event], !(g is [[String: Any]]) { throw Failure("\"hooks.\(event)\" in settings.json ha un'altra forma") }
            var groups = (hooks[event] as? [[String: Any]] ?? []).compactMap { group -> [String: Any]? in
                guard let list = group["hooks"] as? [[String: Any]] else { return group }
                let rest = list.filter { ($0["command"] as? String)?.contains(marker) != true }
                if rest.count == list.count { return group }
                var group = group
                group["hooks"] = rest
                return rest.isEmpty ? nil : group
            }
            if install {
                let waits = event == "PermissionRequest"
                var group: [String: Any] = ["hooks": [["type": "command", "command": command, "timeout": waits ? Approvals.timeout + 15 : 10] as [String: Any]]]
                if waits || event == "PostToolUse" { group["matcher"] = "*" }
                groups.append(group)
            }
            hooks[event] = groups.isEmpty ? nil : groups
        }
        root["hooks"] = hooks.isEmpty ? nil : hooks
        return root
    }
    static func configure(install: Bool) throws {
        let fm = FileManager.default
        var root: [String: Any] = [:], mode: Any = 0o600
        if fm.fileExists(atPath: settings.path) {
            let data = try Data(contentsOf: settings)
            guard let parsed = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { throw Failure("settings.json non è JSON semplice (commenti?)") }
            root = parsed
            mode = try fm.attributesOfItem(atPath: settings.path)[.posixPermissions] ?? mode
            let backup = settings.path + ".phonebox.bak"
            guard fm.createFile(atPath: backup, contents: data, attributes: [.posixPermissions: 0o600]) else { throw Failure("backup non riuscito") }
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup)
        } else if !install { return }
        let out = try JSONSerialization.data(withJSONObject: try edit(root, install: install), options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        try out.write(to: settings, options: .atomic)
        try fm.setAttributes([.posixPermissions: mode], ofItemAtPath: settings.path)
    }
}
