import Foundation

/// The end of a running Claude Code chat, ~/.claude/projects/<folder>/<sessionId>.jsonl, for the session details on the
/// phone: the last messages and tool calls, in the Windows agent's ClaudeTranscript shape. Read-only, local, and only
/// with Settings › AI › "Conversazione di Claude Code sul telefono" on.
enum Transcript {
    static var on: Bool { UserDefaults.standard.bool(forKey: "shareConversation") }
    static let tailBytes = 4 * 1024 * 1024, maxMessages = 30, maxSteps = 12, maxText = 4000

    /// The answer to the phone: no text with the setting off, and only a session Sessions sees running is read.
    static func forPhone(_ id: String, running: [[String: Any]]) -> [String: Any] {
        guard on else { lock.lock(); cache = nil; lock.unlock(); return ["enabled": false] }
        let live = running.contains { $0["id"] as? String == id && $0["tool"] as? String == "claude" }
        let file = live && id.hasPrefix("claude:") ? find(String(id.dropFirst(7))) : nil
        if file == nil { lock.lock(); cache = nil; lock.unlock() }
        let view = file.map(read) ?? (messages: [], steps: [])
        return ["enabled": true, "messages": view.messages, "steps": view.steps]
    }

    /// The id is checked, so it cannot point outside the projects folder.
    static func find(_ session: String, home: URL = FileManager.default.homeDirectoryForCurrentUser) -> URL? {
        guard (8...64).contains(session.count), session.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }) else { return nil }
        let projects = home.appendingPathComponent(".claude/projects")
        let dirs = (try? FileManager.default.contentsOfDirectory(at: projects, includingPropertiesForKeys: nil)) ?? []
        return dirs.map { $0.appendingPathComponent(session + ".jsonl") }.first { FileManager.default.fileExists(atPath: $0.path) }
    }

    typealias View = (messages: [[String: Any]], steps: [[String: Any]])
    // the last file read, kept while it is unchanged: the details poll every 3 s and parsing the tail takes ~0.5 s.
    // It holds chat text, so it goes when the setting is off or the session is no longer asked for (see forPhone).
    private static var cache: (path: String, size: Int, date: Date, view: View)?
    private static let lock = NSLock()

    static func read(_ url: URL) -> View {
        let attrs = try? FileManager.default.attributesOfItem(atPath: url.path)
        let size = attrs?[.size] as? Int ?? -1, date = attrs?[.modificationDate] as? Date ?? .distantPast
        lock.lock(); defer { lock.unlock() }
        if let cache, cache.path == url.path, cache.size == size, cache.date == date { return cache.view }
        let view = readFile(url)
        cache = (url.path, size, date, view)
        return view
    }

    private static func readFile(_ url: URL) -> View {
        guard let fh = try? FileHandle(forReadingFrom: url) else { return ([], []) }
        defer { try? fh.close() }
        let length = (try? fh.seekToEnd()) ?? 0, start = length > UInt64(tailBytes) ? length - UInt64(tailBytes) : 0
        try? fh.seek(toOffset: start)
        let text = String(decoding: (try? fh.readToEnd()) ?? Data(), as: UTF8.self)
        return parse(text.split(separator: "\n", omittingEmptySubsequences: false).dropFirst(start > 0 ? 1 : 0).map(String.init)) // a seek cuts the first line
    }

    static func parse(_ lines: [String]) -> (messages: [[String: Any]], steps: [[String: Any]]) {
        var messages: [(role: String, text: String, at: Int)] = []
        var steps: [(id: String, tool: String, detail: String?, at: Int)] = []
        var pending = Set<String>() // tool calls that have not come back yet
        func addUser(_ raw: String?, _ at: Int) {
            guard let text = clean(raw) else { return }
            messages.append(("user", text, at))
            pending.removeAll() // a new message means the turn before it is over
        }
        func addAssistant(_ raw: String?, _ at: Int) {
            guard let text = clean(raw) else { return }
            // Claude Code writes each block of one reply as its own record: one message
            if let last = messages.last, last.role == "assistant" { messages[messages.count - 1].text = limit(last.text + "\n\n" + text) }
            else { messages.append(("assistant", text, at)) }
        }
        for line in lines where !line.isEmpty && line.utf8.count <= 2 * 1024 * 1024 && (line.contains("\"user\"") || line.contains("\"assistant\"")) {
            guard let rec = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any],
                  let type = rec["type"] as? String, type == "user" || type == "assistant",
                  rec["isSidechain"] as? Bool != true, // a sub-agent's own chat
                  let msg = rec["message"] as? [String: Any], let content = msg["content"] else { continue }
            let at = millis(rec["timestamp"] as? String), meta = rec["isMeta"] as? Bool == true
            if let s = content as? String { if type == "user" && !meta { addUser(s, at) }; continue }
            for block in content as? [[String: Any]] ?? [] {
                switch (block["type"] as? String, type) {
                case ("text", "user") where !meta: addUser(block["text"] as? String, at)
                case ("text", "assistant"): addAssistant(block["text"] as? String, at)
                case ("image", "user") where !meta: addUser("[image]", at)
                case ("tool_use", "assistant"):
                    guard let tool = block["name"] as? String, !tool.isEmpty else { continue }
                    let id = block["id"] as? String ?? UUID().uuidString
                    steps.append((id, tool, detail(tool, block["input"] as? [String: Any]), at))
                    pending.insert(id)
                case ("tool_result", "user"): if let done = block["tool_use_id"] as? String { pending.remove(done) }
                default: break
                }
            }
        }
        return (messages.suffix(maxMessages).map { ["role": $0.role, "text": $0.text, "at": $0.at] },
                steps.suffix(maxSteps).map { ["tool": $0.tool, "detail": $0.detail ?? NSNull(), "at": $0.at, "running": pending.contains($0.id)] })
    }

    /// Drops what Claude Code adds around a message (system reminders, slash-command and background-task markers).
    static func clean(_ raw: String?) -> String? {
        guard var text = raw else { return nil }
        text = text.replacingOccurrences(of: "<system-reminder>[\\s\\S]*?</system-reminder>", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if text.isEmpty || ["<local-command", "<command-", "<task-notification", "[Request interrupted"].contains(where: text.hasPrefix) { return nil }
        return limit(text)
    }

    static func limit(_ s: String) -> String { s.count > maxText ? String(s.prefix(maxText)) + "…" : s }

    /// Only what says what a step touched: a file name, the program a command starts with, a web host.
    static func detail(_ tool: String, _ input: [String: Any]?) -> String? {
        guard let input else { return nil }
        switch tool {
        case "Edit", "MultiEdit", "Write", "Read", "NotebookEdit":
            guard let file = input["file_path"] as? String ?? input["notebook_path"] as? String else { return nil }
            let name = (file.trimmingCharacters(in: CharacterSet(charactersIn: "/\\")) as NSString).lastPathComponent
            return name.isEmpty ? nil : name
        case "Bash": return program(input["command"] as? String)
        case "WebFetch": return (input["url"] as? String).flatMap { URL(string: $0)?.host }
        default: return nil
        }
    }

    // words that start a command line without saying what it runs, and those after which the segment holds no program
    private static let skipped: Set<String> = ["cd", "export", "set", "unset", "source", "for", "if", "while", "do", "then", "else", "time", "sudo", "env", "rtk"]
    private static let skipSegment: Set<String> = ["cd", "export", "set", "unset", "source", "for", "if", "while"]

    /// The program a command line starts, past a leading cd, subshell, assignment or wrapper; never its arguments. Quotes
    /// are respected, and when it cannot tell (an unclosed quote, $( ), a backtick) the answer is nil. Port of the agent's.
    static func program(_ command: String?) -> String? {
        guard let command, !command.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        let c = Array(command)
        var segments: [[(text: String, plain: Bool, prefix: Int)]] = [[]]
        var text = "", plain = true, prefix = 0, inWord = false, quote: Character? = nil
        func taint() { if plain { prefix = text.count; plain = false } }
        func endWord() {
            if inWord { segments[segments.count - 1].append((text, plain, plain ? text.count : prefix)) }
            text = ""; plain = true; prefix = 0; inWord = false
        }
        var i = 0
        while i < c.count {
            let ch = c[i]
            if let q = quote {
                if ch == q { quote = nil }
                else if ch == "\\" && q == "\"" && i + 1 < c.count { i += 1; text.append(c[i]) }
                else if q == "\"" && (ch == "`" || (ch == "$" && i + 1 < c.count && (c[i + 1] == "(" || c[i + 1] == "{"))) { return nil }
                else { text.append(ch) }
                i += 1; continue
            }
            switch ch {
            case "'", "\"": taint(); quote = ch; inWord = true
            case "\\": taint(); inWord = true; if i + 1 < c.count { i += 1; text.append(c[i]) }
            case "`": return nil
            case "$" where i + 1 < c.count && (c[i + 1] == "(" || c[i + 1] == "{"): return nil
            case "$": taint(); inWord = true; text.append(ch)
            case "(" where inWord && text.last == "=": return nil // NAME=(a b): its values are not programs
            case " ", "\t", "(", ")", "{", "}": endWord()
            case ";", "&", "|", "\n": endWord(); if !segments[segments.count - 1].isEmpty { segments.append([]) }
            default: text.append(ch); inWord = true
            }
            i += 1
        }
        if quote != nil { return nil }
        endWord()
        for segment in segments {
            for (word, isPlain, plainPrefix) in segment {
                if let eq = word.firstIndex(of: "="), case let n = word.distance(from: word.startIndex, to: eq), n > 0, n < plainPrefix,
                   !word.first!.isNumber, word[..<eq].allSatisfy({ $0.isLetter || $0.isNumber || $0 == "_" }) { continue } // VAR=value
                if skipped.contains(word) { if skipSegment.contains(word) { break }; continue }
                if word.hasPrefix("-") { return nil }
                guard isPlain, (1...40).contains(word.count), word.allSatisfy({ $0.isLetter || $0.isNumber || "-_./".contains($0) }) else { return nil }
                let name = (word as NSString).lastPathComponent
                return name.isEmpty ? word : name
            }
        }
        return nil
    }

    private static func millis(_ iso: String?) -> Int {
        guard let iso else { return 0 }
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let d = f.date(from: iso) { return Int(d.timeIntervalSince1970 * 1000) }
        f.formatOptions = [.withInternetDateTime]
        return f.date(from: iso).map { Int($0.timeIntervalSince1970 * 1000) } ?? 0
    }
}
