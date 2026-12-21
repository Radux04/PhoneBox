import Foundation
import Network

struct Request {
    let method: String, path: String
    let query: [String: String], headers: [String: String]
    var body = Data()

    /// The request line and headers, or nil when they are malformed or a header is repeated.
    static func parse(_ text: String) -> Request? {
        var lines = text.components(separatedBy: "\r\n")
        let first = lines.removeFirst().split(separator: " ", omittingEmptySubsequences: false)
        guard first.count == 3, first[2].hasPrefix("HTTP/1."), first[1].hasPrefix("/"), let url = URLComponents(string: "http://x" + first[1]) else { return nil }
        var headers: [String: String] = [:]
        for line in lines where !line.isEmpty {
            guard let colon = line.firstIndex(of: ":") else { return nil }
            let name = line[..<colon].lowercased()
            guard headers[name] == nil else { return nil }
            headers[name] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        let query = (url.queryItems ?? []).reduce(into: [String: String]()) { $0[$1.name] = $1.value ?? "" }
        return Request(method: String(first[0]), path: url.path, query: query, headers: headers)
    }
    /// A webhook value: JSON when it says so, otherwise a number, a boolean or text.
    func value() -> Any? {
        if let v = query["value"] { return Self.plain(v) }
        if headers["content-type"]?.lowercased().contains("json") == true { return try? JSONSerialization.jsonObject(with: body, options: .fragmentsAllowed) }
        return Self.plain(String(decoding: body, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines))
    }
    private static func plain(_ text: String) -> Any {
        if let d = Double(text), d.isFinite { return d }
        return ["true", "false"].contains(text) ? (text == "true") as Any : text
    }
}

/// Keys of the attached phones, read over adb (see UsbLink). Every USB request must carry one.
final class Keys {
    private let lock = NSLock()
    private var keys: [String: String] = [:]
    private var unknown = false

    func set(_ serial: String, _ key: String) { lock.lock(); keys[serial] = key; lock.unlock() }
    func retain(_ serials: Set<String>) { lock.lock(); keys = keys.filter { serials.contains($0.key) }; lock.unlock() }
    func has(_ serial: String) -> Bool { lock.lock(); defer { lock.unlock() }; return keys[serial] != nil }
    func takeUnknown() -> Bool { lock.lock(); defer { lock.unlock() }; let was = unknown; unknown = false; return was }

    func allows(_ authorization: String?) -> Bool {
        lock.lock(); defer { lock.unlock() }
        var known = false
        for key in keys.values where sameBytes(authorization ?? "", "Bearer \(key)") { known = true }
        if !known { unknown = true }
        return known
    }
}

/// HTTPS for the phone: a loopback port where "adb reverse" ends and, when turned on, the Wi-Fi port. One request per connection.
final class Server {
    enum Via { case usb, wifi }
    let keys = Keys(), codes = PairingCodes(), media = Media(), calendars = Calendars(), deck = Deck(), commands = Commands(), docker = Docker(), photos = Photos(), feeds = Feeds(), servers = Servers()
    private let push: Push
    let approvals: Approvals
    private let quotas = Quotas()
    private let stats: Stats, processes = Processes(), batteries = Batteries()
    private let queue = DispatchQueue(label: "server"), work = DispatchQueue(label: "work", attributes: .concurrent)
    private var identity: Identity?
    private var usb: NWListener?, wifi: NWListener?
    private var open: [Bool: Int] = [:] // per route: a full Wi-Fi must not lock USB out
    private static let maxHeader = 16 * 1024, maxBody = 64 * 1024, maxOpen = 32
    private var lastRequest = Date.distantPast // on `queue`
    let host = Host.current().localizedName ?? "Mac"

    init(stats: Stats) {
        self.stats = stats
        push = Push()
        approvals = Approvals(push: push)
        approvals.phoneConnected = { [weak self] in self?.phoneActive ?? false }
    }

    var phoneActive: Bool { queue.sync { Date().timeIntervalSince(lastRequest) < 5 } }
    var pin: String { identity?.pin ?? "" }

    func start(_ identity: Identity, ready: @escaping (Result<UInt16, Error>) -> Void) throws {
        self.identity = identity
        usb = try listen(.usb, ready)
    }
    func setWifi(_ on: Bool, ready: @escaping (Result<UInt16, Error>) -> Void) throws {
        wifi?.cancel()
        wifi = nil
        if on { wifi = try listen(.wifi, ready) }
    }

    private func listen(_ via: Via, _ ready: @escaping (Result<UInt16, Error>) -> Void) throws -> NWListener {
        guard let identity else { throw Failure("no certificate") }
        let tls = NWProtocolTLS.Options()
        sec_protocol_options_set_local_identity(tls.securityProtocolOptions, identity.sec)
        sec_protocol_options_set_min_tls_protocol_version(tls.securityProtocolOptions, .TLSv12)
        let params = NWParameters(tls: tls)
        params.allowLocalEndpointReuse = true
        params.requiredLocalEndpoint = via == .usb ? .hostPort(host: .ipv4(.loopback), port: .any)
            : .hostPort(host: .ipv4(.any), port: NWEndpoint.Port(rawValue: Wifi.port)!)
        let l = try NWListener(using: params)
        l.stateUpdateHandler = { [weak l] state in
            switch state {
            case .ready: if let port = l?.port { ready(.success(port.rawValue)) }
            case .failed(let error): ready(.failure(error))
            default: break
            }
        }
        l.newConnectionHandler = { [weak self] in self?.accept($0, via) }
        l.start(queue: queue)
        return l
    }

    private func accept(_ c: NWConnection, _ via: Via) {
        let slot = via == .usb
        guard open[slot, default: 0] < Self.maxOpen else { c.cancel(); return }
        open[slot, default: 0] += 1
        var counted = true
        c.stateUpdateHandler = { [weak self, weak c] state in
            switch state {
            case .failed: c?.cancel()
            case .cancelled: if counted { counted = false; self?.open[slot, default: 1] -= 1 }
            default: break
            }
        }
        var served = false
        queue.asyncAfter(deadline: .now() + 10) { [weak c] in if !served { c?.cancel() } }
        c.start(queue: queue)
        receiveHead(c, Data(), via) { served = true }
    }

    private func receiveHead(_ c: NWConnection, _ data: Data, _ via: Via, _ served: @escaping () -> Void) {
        c.receive(minimumIncompleteLength: 1, maximumLength: Self.maxHeader) { [weak self] chunk, _, done, error in
            guard let self else { return c.cancel() }
            let all = data + (chunk ?? Data())
            if let end = all.range(of: Data("\r\n\r\n".utf8)) {
                guard let r = Request.parse(String(decoding: all[..<end.lowerBound], as: UTF8.self)) else { served(); return self.reply(c, 400, ["error": "bad request"]) }
                // who is asking comes before the body: a request without a key costs no buffer
                let claim = via == .wifi && r.method == "POST" && r.path == "/api/pair/claim"
                if r.headers["origin"] != nil { served(); return self.reply(c, 403, ["error": "not allowed here"]) }
                if !claim && !self.allowed(r, via) { served(); return self.reply(c, 401, ["error": "unknown key"]) }
                let length = Int(r.headers["content-length"] ?? "0") ?? -1
                guard length >= 0, length <= (claim ? 1024 : Self.maxBody), r.headers["transfer-encoding"] == nil else { served(); return self.reply(c, 413, ["error": "request too large"]) }
                self.receiveBody(c, r, Data(all[end.upperBound...]), length, via, claim, served)
            } else if done || error != nil || all.count > Self.maxHeader { served(); c.cancel() }
            else { self.receiveHead(c, all, via, served) }
        }
    }

    private func receiveBody(_ c: NWConnection, _ r: Request, _ data: Data, _ length: Int, _ via: Via, _ claim: Bool, _ served: @escaping () -> Void) {
        if data.count >= length {
            served()
            var r = r
            r.body = data.prefix(length)
            return claim ? self.claim(c, r) : handle(c, r, via)
        }
        c.receive(minimumIncompleteLength: 1, maximumLength: length - data.count) { [weak self] chunk, _, done, error in
            guard let self, let chunk, error == nil else { served(); return c.cancel() }
            if done && data.count + chunk.count < length { served(); return c.cancel() }
            self.receiveBody(c, r, data + chunk, length, via, claim, served)
        }
    }

    private func allowed(_ r: Request, _ via: Via) -> Bool {
        let authorization = r.headers["authorization"]
        return via == .usb ? keys.allows(authorization) : Wifi.enabled && sameBytes(authorization ?? "", "Bearer \(Wifi.token)")
    }

    private var pairing: [String: Any] {
        ["enabled": true, "pc": host, "port": Int(Wifi.port), "token": Wifi.token, "fingerprint": pin, "hosts": Wifi.addresses(), "macs": [String]()]
    }

    private func claim(_ c: NWConnection, _ r: Request) {
        let code = (try? JSONSerialization.jsonObject(with: r.body) as? [String: Any])?["code"] as? String
        guard Wifi.enabled, let code, codes.claim(code) else { return reply(c, 403, ["error": "code rejected"]) }
        reply(c, 200, pairing)
    }

    private func handle(_ c: NWConnection, _ r: Request, _ via: Via) {
        lastRequest = Date()
        let parts = r.path.split(separator: "/").map(String.init).dropFirst() // without "api"
        let p = Array(parts)
        guard r.path.hasPrefix("/api/"), let head = p.first else { return reply(c, 404, ["error": "not supported"]) }
        if r.method == "GET", read(r, head, p, { self.reply(c, $0, $1, $2) }) { return }
        switch (r.method, head, p.count) {
        case ("GET", "stream", 1): stream(c, r, via)
        case ("GET", "config", 1):
            guard let config = Config.json() else { return reply(c, 500, ["error": "config.json is not valid JSON"]) }
            reply(c, 200, ["version": Config.version, "config": Config.forPhone(config, Screen.of(r.headers))])
        case ("GET", "pair", 1) where via == .usb: reply(c, 200, Wifi.enabled ? pairing : ["enabled": false, "pc": host])
        case ("POST", "phone", 2) where p[1] == "battery": reply(c, 200, [:])
        case ("POST", "media", 2) where p[1] == "library":
            let ok = DispatchQueue.main.sync { Media.playFromLibrary(playlist: r.query["playlist"], song: r.query["song"], shuffle: r.query["shuffle"] == "true") }
            reply(c, ok ? 200 : 400, ["ok": ok])
        case ("POST", "media", 2):
            media.control(p[1], ms: r.query["ms"].flatMap { Int($0) }) { [weak self] ok in
                guard let self else { return }
                self.reply(c, ok ? 200 : 400, ["ok": ok, "media": self.media.snapshot(wanted: true) ?? NSNull()])
            }
        case ("POST", "volume", 1):
            let ok: Bool
            switch r.query["op"] {
            case "mute": ok = Audio.toggleMute()
            case "up": ok = Audio.step(5)
            case "down": ok = Audio.step(-5)
            default: ok = Int(r.query["level"] ?? "").map { Audio.set(level: $0) } ?? false
            }
            reply(c, ok ? 200 : 400, Audio.snapshot() ?? [:])
        case ("POST", "run", 2):
            if r.query["hold"] == "true" || r.query["value"] != nil { return reply(c, 400, ["error": "not supported"]) }
            work.async { let error = Shortcuts.execute(p[1]); self.reply(c, error == nil ? 200 : 500, error.map { ["error": $0] } ?? ["ok": true]) }
        case ("POST", "controls", 3) where p[1] == "command":
            DispatchQueue.main.async { self.deck.command(p[2], r.query) { self.reply(c, 200, $0) } }
        case ("POST", "docker", 3):
            let screen = Screen.of(r.headers)
            work.async { let error = self.docker.act(p[1], p[2]) { Self.dockerControl(screen) }; self.reply(c, error == nil ? 200 : 400, error.map { ["error": $0] } ?? ["ok": true]) }
        case ("POST", "feeds", 2) where p[1] == "open":
            guard Self.feedsOpen(Config.json() ?? [:], Screen.of(r.headers)) else { return reply(c, 400, ["error": "Opening articles is off: turn on \"Open articles on the PC\" in the News feeds widget's settings"]) }
            let id = r.query["id"] ?? ""
            DispatchQueue.main.async { let error = self.feeds.open(id); self.reply(c, error == nil ? 200 : 400, error.map { ["error": $0] } ?? ["ok": true]) }
        case ("POST", "apps", 2) where p[1] == "open":
            guard Config.shows("apps", Config.json() ?? [:], Screen.of(r.headers)) else { return reply(c, 403, ["error": "Add an All apps widget to a page to open apps from the phone"]) }
            let id = r.query["id"] ?? ""
            DispatchQueue.main.async { Apps.open(id) { self.reply(c, $0 ? 200 : 400, $0 ? ["ok": true] : ["error": "unknown app"]) } }
        case ("POST", "dock", 2) where p[1] == "open":
            // only while a visible page has the widget
            guard Config.shows("dock", Config.json() ?? [:], Screen.of(r.headers)) else { return reply(c, 403, ["error": "no Dock widget on a page"]) }
            let id = r.query["id"] ?? ""
            DispatchQueue.main.async { Dock.show(id) { self.reply(c, $0 ? 200 : 404, ["ok": $0]) } }
        case ("POST", "procs", 2) where p[1] == "kill":
            guard Config.allowKill(Screen.of(r.headers)) else { return reply(c, 403, ["killed": 0, "failed": 0, "error": "Terminating processes is disabled in the settings"]) }
            let pid = r.query["pid"]
            if pid != nil && Int32(pid!) == nil { return reply(c, 400, ["error": "bad pid"]) }
            work.async {
                let result = self.processes.end(name: r.query["name"], pid: pid.flatMap { Int32($0) })
                self.reply(c, (result["killed"] as? Int ?? 0) > 0 ? 200 : 409, result)
            }
        case ("GET", "approvals", 1): reply(c, 200, approvals.snapshot)
        case ("POST", "approvals", 2): reply(c, approvals.decide(p[1], r.query["decision"] ?? "") ? 200 : 404, [:])
        case ("POST", "widget", 4) where p[3] == "note":
            let (code, body) = Config.setNote(page: p[1], widget: p[2], text: r.query["text"], version: r.query["version"], screen: Screen.of(r.headers))
            reply(c, code, body)
        case ("POST", "push", 2), ("PUT", "push", 2):
            guard let value = r.value() else { return reply(c, 400, ["error": "invalid JSON"]) }
            let error = push.set(p[1], value, ttl: Int(r.query["ttl"] ?? ""))
            reply(c, error == nil ? 200 : 400, error.map { ["error": $0] } ?? ["ok": true, "key": p[1], "version": push.version])
        case ("DELETE", "push", 2): reply(c, push.remove(p[1]) ? 200 : 404, [:])
        case ("POST", "notify", 1):
            guard let value = r.value() else { return reply(c, 400, ["error": "invalid JSON"]) }
            let data = value as? [String: Any] ?? ["text": "\(value)"]
            guard data["text"] != nil || data["title"] != nil else { return reply(c, 400, ["error": "give a text or a title"]) }
            reply(c, 200, push.emit("notify", data))
        case ("POST", "goto", 2):
            reply(c, 200, push.emit("goto", ["next", "prev"].contains(p[1]) ? ["step": p[1]] : ["page": p[1]]))
        default: reply(c, 404, ["error": "not supported"])
        }
    }

    /// The editor's preview: reads only, and it does not count as a connected phone.
    func preview(_ r: Request, _ answer: @escaping (Int, Data, String) -> Void) {
        queue.async {
            let p = Array(r.path.split(separator: "/").map(String.init).dropFirst())
            guard r.path.hasPrefix("/api/"), let head = p.first, self.read(r, head, p, answer) else { return answer(404, Data("{}".utf8), "application/json") }
        }
    }

    /// The requests that change nothing; false for any other.
    private func read(_ r: Request, _ head: String, _ p: [String], _ answer: @escaping (Int, Data, String) -> Void) -> Bool {
        func reply(_ code: Int, _ body: [String: Any]) { answer(code, Self.encode(body), "application/json; charset=utf-8") }
        func reply(_ code: Int, _ data: Data, _ type: String) { answer(code, data, type) }
        switch (head, p.count) {
        case ("state", 1):
            // ?ev=: what the panel polls with when its stream is down
            reply(200, state(events: Int(r.query["ev"] ?? "").map { push.since($0) } ?? []))
        case ("media", 1): reply(200, ["media": media.snapshot(wanted: true) ?? NSNull()])
        case ("media", 2) where p[1] == "library":
            work.async { reply(200, DispatchQueue.main.sync { Media.library(playlist: r.query["playlist"], search: r.query["q"]) }) }
        case ("media", 2) where p[1] == "libart":
            work.async {
                if let jpeg = DispatchQueue.main.sync(execute: { Media.libraryArt(playlist: r.query["playlist"], song: r.query["song"]) }) { reply(200, jpeg, "image/jpeg") }
                else { reply(404, ["error": "no artwork"]) }
            }
        case ("procs", 1): work.async { reply(200, self.processes.groups(top: Int(r.query["top"] ?? "") ?? 40)) }
        case ("procs", 2) where p[1] == "detail": work.async { reply(200, self.processes.detail(r.query["name"] ?? "")) }
        case ("quotas", 1): work.async { reply(200, self.quotas.snapshot()) }
        case ("calendar", 1): work.async { reply(200, self.calendars.snapshot()) }
        case ("art", 1):
            if let jpeg = media.artwork { reply(200, jpeg, "image/jpeg") } else { reply(404, ["error": "no artwork"]) }
        case ("shortcuts", 2) where p[1] == "icon":
            let id = r.query["id"] ?? "", uploaded = r.query["upload"] == "true" // there are no uploads here
            DispatchQueue.main.async { if !uploaded, let png = ShortcutIcons.png(id) { reply(200, png, "image/png") } else { reply(404, [:]) } }
        case ("controls", 2) where p[1] == "state": DispatchQueue.main.async { reply(200, self.deck.state()) }
        case ("dock", 1): DispatchQueue.main.async { reply(200, ["apps": Dock.list()]) }
        case ("dock", 2) where p[1] == "icon":
            let id = r.query["id"] ?? ""
            DispatchQueue.main.async { if let png = Dock.png(id) { reply(200, png, "image/png") } else { reply(404, [:]) } }
        case ("widget", 3):
            let screen = Screen.of(r.headers)
            work.async { if let out = self.commands.get(page: p[1], widget: p[2], screen: screen, force: r.query["force"] == "true") { reply(200, out) } else { reply(404, ["error": "no such widget"]) } }
        case ("docker", 1):
            let control = Self.dockerControl(Screen.of(r.headers))
            work.async { reply(200, ["snapshot": self.docker.snapshot(), "control": control]) }
        case ("photos", 1), ("photos", 2):
            // the folder is read only for a Photos widget on a page
            if !Config.shows("photos", Config.json() ?? [:], Screen.of(r.headers)) { reply(404, ["error": "no Photos widget on a page"]) }
            else { work.async { if p.count == 1 { reply(200, self.photos.list()) } else if let jpeg = self.photos.jpeg(p[1]) { reply(200, jpeg, "image/jpeg") } else { reply(404, ["error": "no such photo"]) } } }
        case ("servers", 1):
            // ssh runs only for a Servers widget on a page
            if !Config.shows("servers", Config.json() ?? [:], Screen.of(r.headers)) { reply(404, ["error": "no Servers widget on a page"]) }
            else { reply(200, servers.snapshot()) }
        case ("feeds", 1):
            let screen = Screen.of(r.headers), config = Config.json() ?? [:]
            if !Config.shows("feeds", config, screen) { reply(404, ["error": "no News feeds widget on a page"]) }
            else { reply(200, feeds.snapshot(canOpen: Self.feedsOpen(config, screen))) }
        case ("apps", 1):
            let canOpen = Config.shows("apps", Config.json() ?? [:], Screen.of(r.headers))
            DispatchQueue.main.async { reply(200, ["supported": true, "canOpen": canOpen, "apps": Apps.list().map { ["id": $0.id, "name": $0.name] }]) }
        case ("apps", 2) where p[1] == "icon":
            let id = r.query["id"] ?? ""
            DispatchQueue.main.async { if let png = Apps.png(id) { reply(200, png, "image/png") } else { reply(404, [:]) } }
        case ("batteries", 1): work.async { reply(200, ["devices": self.batteries.snapshot()]) }
        case ("work", 1): work.async { reply(200, Self.workFeed()) }
        case ("work", 2) where p[1] == "conversation":
            let id = r.query["id"] ?? ""
            work.async { reply(200, Transcript.forPhone(id, running: Sessions.snapshot())) }
        case ("push", 1): reply(200, push.snapshot)
        default: return false
        }
        return true
    }

    /// Microphone and camera in use, for On air: read at most every 2 s, since the state goes out once a second.
    private var privacyRead: (at: Date, value: [String: Any])?
    private let privacyLock = NSLock()
    private func privacy() -> [String: Any] {
        privacyLock.lock(); defer { privacyLock.unlock() }
        if let privacyRead, Date().timeIntervalSince(privacyRead.at) < 2 { return privacyRead.value }
        let value = Devices.privacy()
        privacyRead = (Date(), value)
        return value
    }
    private static func feedsOpen(_ config: [String: Any], _ screen: Screen) -> Bool {
        Config.widgets(config, screen).contains { $0["type"] as? String == "feeds" && ($0["options"] as? [String: Any])?["open"] as? Bool == true }
    }
    private static func dockerControl(_ screen: Screen) -> Bool {
        Config.widgets(Config.json() ?? [:], screen).contains { $0["type"] as? String == "docker" && ($0["options"] as? [String: Any])?["control"] as? Bool == true }
    }
    private static func workFeed() -> [String: Any] {
        let config = Config.json() ?? [:]
        let github = Screen.allCases.contains { Config.shows("github", config, $0) }
        return ["sessions": Sessions.snapshot(), "github": GitHub.snapshot(shown: github)]
    }

    private func state(events: [[String: Any]] = []) -> [String: Any] {
        var body: [String: Any] = ["ts": Int(Date().timeIntervalSince1970 * 1000), "host": host, "os": "macos", "cfgVersion": Config.version, "pushVersion": push.version,
         "evSeq": push.seq, "events": events, "pc": stats.current ?? NSNull(), "media": media.snapshot(wanted: false) ?? NSNull(),
         "audio": Audio.snapshot() ?? NSNull(), "privacy": privacy(), "rules": [Any](), "toggles": [String: Any](), "cycles": [String: Any]()]
        if UserDefaults.standard.bool(forKey: "followScreen") { body["screenOff"] = ScreenWatch.off }
        return body
    }

    /// Sorted keys: a dictionary's own order changes every time, and the panel rebuilds its pages when the config's text differs.
    static func encode(_ body: Any) -> Data { JSONSerialization.isValidJSONObject(body) ? (try? JSONSerialization.data(withJSONObject: body, options: .sortedKeys)) ?? Data("{}".utf8) : Data("{}".utf8) }

    private func reply(_ c: NWConnection, _ code: Int, _ body: [String: Any]) {
        reply(c, code, Self.encode(body), "application/json; charset=utf-8")
    }
    private func reply(_ c: NWConnection, _ code: Int, _ data: Data, _ type: String) {
        let head = "HTTP/1.1 \(code) \(code == 200 ? "OK" : "Error")\r\nContent-Type: \(type)\r\nX-Content-Type-Options: nosniff\r\nContent-Length: \(data.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        c.send(content: Data(head.utf8) + data, contentContext: .finalMessage, isComplete: true, completion: .contentProcessed { _ in c.cancel() })
    }

    /// Server-sent events: "event" and "work" when there is something new, "state" once a second. The key is checked for
    /// every frame, so unplugging the phone or turning Wi-Fi off ends the stream.
    private func stream(_ c: NWConnection, _ r: Request, _ via: Via) {
        var seq = push.seq, lastWork = Data(), tick = 0
        func frame() {
            guard allowed(r, via) else { return c.cancel() }
            lastRequest = Date()
            var out = Data()
            func add(_ name: String, _ body: Data) { out += Data("event: \(name)\ndata: ".utf8) + body + Data("\n\n".utf8) }
            for e in push.since(seq) { add("event", Self.encode(e)); seq = e["seq"] as! Int }
            add("state", Self.encode(state()))
            if tick % 2 == 0 {
                let body = (try? JSONSerialization.data(withJSONObject: Self.workFeed(), options: .sortedKeys)) ?? Data()
                if body != lastWork, !body.isEmpty { lastWork = body; add("work", body) }
            }
            tick += 1
            c.send(content: out, completion: .contentProcessed { [weak self] error in
                if error != nil { return c.cancel() }
                self?.queue.asyncAfter(deadline: .now() + 1) { frame() }
            })
        }
        let head = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n"
        c.send(content: Data(head.utf8), completion: .contentProcessed { error in if error != nil { c.cancel() } else { frame() } })
    }
}
