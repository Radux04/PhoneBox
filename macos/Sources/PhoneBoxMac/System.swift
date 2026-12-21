import AppKit
import ImageIO
import CoreAudio
import AudioToolbox

/// Volume and mute of the default output (CoreAudio, no helper process).
enum Audio {
    private static func output() -> AudioDeviceID? {
        var id = AudioDeviceID(0), size = UInt32(MemoryLayout<AudioDeviceID>.size)
        var a = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        return AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &a, 0, nil, &size, &id) == noErr && id != 0 ? id : nil
    }
    private static func address(_ selector: AudioObjectPropertySelector) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: kAudioDevicePropertyScopeOutput, mElement: kAudioObjectPropertyElementMain)
    }
    private static func get<T>(_ id: AudioDeviceID, _ selector: AudioObjectPropertySelector, _ initial: T) -> T? {
        var value = initial, size = UInt32(MemoryLayout<T>.size), a = address(selector)
        return AudioObjectGetPropertyData(id, &a, 0, nil, &size, &value) == noErr ? value : nil
    }
    private static func set<T>(_ id: AudioDeviceID, _ selector: AudioObjectPropertySelector, _ value: T) -> Bool {
        var value = value, a = address(selector)
        var settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(id, &a, &settable) == noErr, settable.boolValue else { return false }
        return AudioObjectSetPropertyData(id, &a, 0, nil, UInt32(MemoryLayout<T>.size), &value) == noErr
    }
    private static let volume = kAudioHardwareServiceDeviceProperty_VirtualMainVolume

    static func snapshot() -> [String: Any]? {
        guard let id = output() else { return nil }
        let level = get(id, volume, Float32(0))
        return ["volume": Int(((level ?? 0) * 100).rounded()), "muted": get(id, kAudioDevicePropertyMute, UInt32(0)) == 1, "canControl": level != nil]
    }
    static func set(level: Int) -> Bool { output().map { set($0, volume, Float32(min(100, max(0, level))) / 100) } ?? false }
    static func step(_ delta: Int) -> Bool { snapshot().map { set(level: ($0["volume"] as? Int ?? 0) + delta) } ?? false }
    static func toggleMute() -> Bool {
        guard let id = output(), let muted = get(id, kAudioDevicePropertyMute, UInt32(0)) else { return false }
        return set(id, kAudioDevicePropertyMute, UInt32(muted == 1 ? 0 : 1))
    }
}

/// Now playing from Spotify or Music over AppleScript, only while one runs and a panel asks. macOS closed the system-wide
/// now-playing API to other apps. NSAppleScript runs on the main thread; every call has a 2 s limit.
final class Media {
    private let lock = NSLock()
    private var shown: (data: [String: Any], at: Date)?
    private var asked = Date.distantPast
    private var reading = false
    // the id starts at the clock: a restarted agent must not reuse the id of a cover the panel still shows
    private var art: (id: Int, key: String, jpeg: Data?) = (Int(Date().timeIntervalSince1970), "", nil)
    private var artTries = 0

    var artwork: Data? { lock.lock(); defer { lock.unlock() }; return art.jpeg }

    /// The track's cover as a small JPEG. Music hands it over locally; Spotify only gives an address on its image host.
    private func loadArt(_ m: [String: Any]) {
        let app = m["app"] as? String ?? "", key = [app, m["title"], m["artist"], m["album"]].map { "\($0 ?? "")" }.joined(separator: "\n")
        lock.lock()
        let same = key == art.key
        if !same { art = (art.id, key, nil); artTries = 0 }
        // a streamed track's cover often arrives some seconds after the track itself
        let wanted = !m.isEmpty && art.jpeg == nil && artTries < 15
        if wanted { artTries += 1 }
        let tries = artTries
        lock.unlock()
        if !wanted { return }
        func store(_ data: Data?) {
            guard let data, let jpeg = Self.jpeg(data) else { return }
            lock.lock(); defer { lock.unlock() }
            if art.key == key, art.jpeg == nil { art = (art.id + 1, key, jpeg) } // another track may have started
        }
        if app == "Music" {
            var error: NSDictionary?
            let out = NSAppleScript(source: "with timeout of 2 seconds\ntell application \"Music\" to return data of artwork 1 of current track\nend timeout")?.executeAndReturnError(&error)
            store(out?.data)
            // streamed tracks often have no cover in Music at all
            if out?.data.isEmpty != false, [2, 6, 12].contains(tries), UserDefaults.standard.bool(forKey: "artSearch") { Self.searchArt(m, store) }
        } else if let url = Self.script("Spotify", "return artwork url of current track").flatMap(URL.init(string:)), Self.artHost(url) {
            URLSession.shared.dataTask(with: URLRequest(url: url, timeoutInterval: 5)) { data, _, _ in store(data) }.resume()
        }
    }
    private static let web = URLSession(configuration: .ephemeral)

    /// Asks the iTunes Search API with the track's title and artist, at most three times per track (a search can fail) and only while switched on.
    private static func searchArt(_ m: [String: Any], _ store: @escaping (Data?) -> Void) {
        let title = m["title"] as? String ?? "", artist = m["artist"] as? String ?? "", album = m["album"] as? String ?? ""
        guard !title.isEmpty, !artist.isEmpty else { return }
        var u = URLComponents(string: "https://itunes.apple.com/search")!
        u.queryItems = [.init(name: "term", value: "\(artist) \(title)"), .init(name: "media", value: "music"), .init(name: "entity", value: "song"),
                        .init(name: "limit", value: "25"), .init(name: "country", value: Locale.current.region?.identifier ?? "US")]
        web.dataTask(with: URLRequest(url: u.url!, timeoutInterval: 5)) { data, _, _ in
            guard let data, let url = bestArt(data, title, artist, album) else { return }
            web.dataTask(with: URLRequest(url: url, timeoutInterval: 5)) { image, _, _ in store(image) }.resume()
        }.resume()
    }
    /// The cover of a result with the same artist and title, from the same album when there is one; nil rather than a wrong cover.
    static func bestArt(_ data: Data, _ title: String, _ artist: String, _ album: String) -> URL? {
        func norm(_ s: Any?) -> String {
            ((s as? String) ?? "").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).filter { $0.isLetter || $0.isNumber }
        }
        let results = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["results"] as? [[String: Any]] ?? []
        let same = results.filter { norm($0["trackName"]) == norm(title) && norm($0["artistName"]) == norm(artist) }
        let pick = same.first { norm($0["collectionName"]) == norm(album) } ?? same.first
        guard let s = (pick?["artworkUrl100"] as? String)?.replacingOccurrences(of: "/100x100bb", with: "/600x600bb"), let url = URL(string: s),
              url.scheme == "https", url.port == nil, url.host?.hasSuffix(".mzstatic.com") == true else { return nil }
        return url
    }
    static func artHost(_ url: URL) -> Bool { url.scheme == "https" && url.host == "i.scdn.co" && url.port == nil }
    private static func jpeg(_ data: Data, size: Int = 600) -> Data? {
        guard data.count < 40_000_000, let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: size]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .jpeg, properties: [.compressionFactor: 0.85])
    }

    static func running() -> [(name: String, bundle: String)] {
        [("Spotify", "com.spotify.client"), ("Music", "com.apple.Music")].filter { !NSRunningApplication.runningApplications(withBundleIdentifier: $0.1).isEmpty }
    }
    static func script(_ app: String, _ body: String) -> String? {
        var error: NSDictionary?
        let source = "with timeout of 2 seconds\ntell application \"\(app)\"\n\(body)\nend tell\nend timeout"
        if compiled[source] == nil { compiled[source] = NSAppleScript(source: source) }
        return compiled[source]?.executeAndReturnError(&error).stringValue
    }
    nonisolated(unsafe) private static var compiled: [String: NSAppleScript] = [:] // main thread; the sources are a few fixed texts

    /// The last reading; a new one starts when a widget asked for it.
    func snapshot(wanted: Bool) -> [String: Any]? {
        lock.lock(); defer { lock.unlock() }
        if wanted { asked = Date() }
        if !reading, Date().timeIntervalSince(asked) < 15, Date().timeIntervalSince(shown?.at ?? .distantPast) > 2 {
            reading = true
            DispatchQueue.main.async { self.read() }
        }
        guard let shown, Date().timeIntervalSince(shown.at) < 20, !shown.data.isEmpty else { return nil }
        var m = shown.data
        m["artId"] = art.jpeg == nil ? 0 : art.id
        m["ageMs"] = Int(Date().timeIntervalSince(shown.at) * 1000)
        return m
    }

    private func read() {
        var best: [String: Any] = [:]
        for app in Self.running() {
            // Spotify gives the length in milliseconds, Music in seconds
            let sep = "(character id 31)"
            guard let out = Self.script(app.name, "if player state is stopped then return \"\"\nset t to current track\nreturn (name of t) & \(sep) & (artist of t) & \(sep) & (album of t) & \(sep) & (player state as text) & \(sep) & ((player position * 1000) as integer) & \(sep) & (((duration of t) \(app.name == "Music" ? "* 1000" : "* 1")) as integer)") else { continue }
            guard let m = Self.parse(out, app.name) else { continue }
            if best.isEmpty || (m["playing"] as? Bool == true && best["playing"] as? Bool != true) { best = m }
        }
        lock.lock(); shown = (best, Date()); reading = false; lock.unlock()
        loadArt(best)
    }

    /// Music's playlists, the songs of one, or a search of the library, for the panel's picker. Main thread.
    static func library(playlist: String?, search: String?) -> [String: Any] {
        guard !NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.Music").isEmpty else { return ["error": "Music is not open"] }
        func list(_ d: NSAppleEventDescriptor?) -> [String] { (0..<(d?.numberOfItems ?? 0)).map { d?.atIndex($0 + 1)?.stringValue ?? "" } }
        func items(_ body: String, _ keys: [String]) -> [[String: Any]]? {
            var error: NSDictionary?
            guard let d = NSAppleScript(source: "with timeout of 10 seconds\ntell application \"Music\"\n\(body)\nend tell\nend timeout")?.executeAndReturnError(&error), error == nil else { return nil }
            let columns = keys.indices.map { list(d.atIndex($0 + 1)) }
            return (0..<(columns.first?.count ?? 0)).map { i in Dictionary(uniqueKeysWithValues: keys.indices.map { (keys[$0], columns[$0][safe: i] ?? "") }) }
        }
        let songs = ["id", "name", "artist"]
        if let playlist {
            guard isId(playlist) else { return ["error": "bad playlist"] }
            let body = "set p to first user playlist whose persistent ID is \"\(playlist)\"\nset n to count tracks of p\nif n > 300 then set n to 300\nif n is 0 then return {{}, {}, {}}\n"
                + "return {persistent ID of tracks 1 thru n of p, name of tracks 1 thru n of p, artist of tracks 1 thru n of p}"
            return items(body, songs).map { ["songs": $0] } ?? ["error": "Music did not answer"]
        }
        if let search {
            let text = String(search.unicodeScalars.filter { $0.value >= 32 && $0 != "\"" && $0 != "\\" }.prefix(100))
            guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return ["songs": []] }
            let body = "set r to search library playlist 1 for \"\(text)\" only songs\nset a to {}\nset b to {}\nset c to {}\n"
                + "if r is missing value then return {a, b, c}\nrepeat with t in r\nif (count a) is 50 then exit repeat\nset end of a to persistent ID of t\nset end of b to name of t\nset end of c to artist of t\nend repeat\nreturn {a, b, c}"
            return items(body, songs).map { ["songs": $0] } ?? ["error": "Music did not answer"]
        }
        return items("return {persistent ID of every user playlist whose special kind is not folder, name of every user playlist whose special kind is not folder}", ["id", "name"]).map { ["playlists": $0] }
            ?? ["error": "Music did not answer"]
    }
    /// A small cover for the picker: a song's, or a playlist's (its first song's). Cached, misses too. Main thread.
    static func libraryArt(playlist: String?, song: String?) -> Data? {
        let key = (playlist ?? "") + "/" + (song ?? "")
        if let hit = artCache[key] { return hit }
        guard playlist.map(isId) != false, song.map(isId) != false, playlist != nil || song != nil else { return nil }
        let track = song.map { "(first track of library playlist 1 whose persistent ID is \"\($0)\")" }
            ?? "track 1 of (first user playlist whose persistent ID is \"\(playlist!)\")"
        var error: NSDictionary?
        let out = NSAppleScript(source: "with timeout of 5 seconds\ntell application \"Music\" to return data of artwork 1 of \(track)\nend timeout")?.executeAndReturnError(&error)
        let jpeg = error == nil ? out.flatMap { jpeg($0.data, size: 300) } : nil
        if artCache.count > 600 { artCache.removeAll() }
        artCache[key] = jpeg
        return jpeg
    }
    nonisolated(unsafe) private static var artCache: [String: Data?] = [:] // main thread

    /// Plays a song from a playlist (and goes on with that playlist), a song from the library, or a whole playlist, in order or shuffled. Main thread.
    static func playFromLibrary(playlist: String?, song: String?, shuffle: Bool = false) -> Bool {
        guard playlist.map(isId) != false, song.map(isId) != false, playlist != nil || song != nil else { return false }
        let from = playlist.map { "(first user playlist whose persistent ID is \"\($0)\")" } ?? "library playlist 1"
        let what = song.map { "(first track of \(from) whose persistent ID is \"\($0)\")" } ?? from
        var error: NSDictionary?
        NSAppleScript(source: "with timeout of 5 seconds\ntell application \"Music\"\nset shuffle enabled to \(shuffle)\nplay \(what)\nend tell\nend timeout")?.executeAndReturnError(&error)
        return error == nil
    }
    /// Music's persistent IDs are 16 hex digits; nothing else reaches a script.
    static func isId(_ s: String) -> Bool { s.count == 16 && s.allSatisfy(\.isHexDigit) }

    static func parse(_ out: String, _ app: String) -> [String: Any]? {
        let f = out.components(separatedBy: "\u{1f}")
        guard f.count == 6, !f[0].isEmpty else { return nil }
        return ["app": app, "title": f[0], "artist": f[1], "album": f[2], "playing": f[3] == "playing", "posMs": Int(f[4]) ?? 0,
                "durMs": Int(f[5]) ?? 0, "artId": 0, "canSeek": true, "playbackRate": 1.0]
    }

    func control(_ action: String, ms: Int?, done: @escaping (Bool) -> Void) {
        let body: String
        switch action {
        case "playpause": body = "playpause"
        case "next": body = "next track"
        case "prev": body = "previous track"
        case "seek": guard let ms, ms >= 0 else { return done(false) }; body = "set player position to \(Double(ms) / 1000)"
        default: return done(false)
        }
        DispatchQueue.main.async {
            let apps = Self.running()
            self.lock.lock(); let name = self.shown?.data["app"] as? String; self.lock.unlock()
            guard let app = apps.first(where: { $0.name == name }) ?? apps.first else { return done(false) }
            var error: NSDictionary?
            let script = NSAppleScript(source: "with timeout of 2 seconds\ntell application \"\(app.name)\" to \(body)\nend timeout")
            script?.executeAndReturnError(&error)
            self.read()
            done(error == nil)
        }
    }
}

/// The real icon of the app a shortcut opens; builtins and plain commands keep their emoji.
enum ShortcutIcons {
    static func app(_ s: [String: Any]) -> URL? {
        guard let cmd = s["cmd"] as? String else { return nil }
        if cmd.hasPrefix("https://") || cmd.hasPrefix("http://") { return URL(string: cmd).flatMap { NSWorkspace.shared.urlForApplication(toOpen: $0) } }
        if cmd == "/usr/bin/open" {
            let args = s["args"] as? [String] ?? []
            guard args.count > 1 else { return nil }
            if args[0] == "-b" { return NSWorkspace.shared.urlForApplication(withBundleIdentifier: args[1]) }
            return args[0] == "-a" ? find(args[1]) : nil
        }
        return cmd.range(of: ".app/").map { URL(fileURLWithPath: String(cmd[..<$0.lowerBound]) + ".app") }.flatMap(existing)
    }
    private static func existing(_ url: URL) -> URL? { FileManager.default.fileExists(atPath: url.path) ? url : nil }
    private static func find(_ name: String) -> URL? {
        if name.hasPrefix("/") { return existing(URL(fileURLWithPath: name)) }
        let file = name.hasSuffix(".app") ? name : name + ".app"
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        // shortcut: the usual folders only, use Launch Services if apps elsewhere are needed
        return ["/Applications", "/System/Applications", "/System/Applications/Utilities", "/Applications/Utilities", "/System/Library/CoreServices", home + "/Applications"]
            .lazy.compactMap { existing(URL(fileURLWithPath: $0 + "/" + file)) }.first
    }
    /// Changes when the app is replaced.
    static func revision(_ s: [String: Any]) -> Int? {
        app(s).map { Int(((try? $0.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast).timeIntervalSince1970) }
    }
    static func png(_ id: String) -> Data? {
        Config.shortcuts().first { $0["id"] as? String == id }.flatMap(app).flatMap { png($0) }
    }
    static func png(_ url: URL) -> Data? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 256, pixelsHigh: 256, bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                         isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
        NSWorkspace.shared.icon(forFile: url.path).draw(in: NSRect(x: 0, y: 0, width: 256, height: 256))
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])
    }
}

/// The open apps that have a Dock icon, oldest first. Main thread only.
enum Dock {
    private static var open: [NSRunningApplication] {
        var seen = Set<String>()
        return NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && !$0.isTerminated && $0.bundleURL != nil && $0.bundleIdentifier.map { seen.insert($0).inserted } == true }
            .sorted { ($0.launchDate ?? .distantPast) < ($1.launchDate ?? .distantPast) }
    }
    private static func app(_ id: String) -> NSRunningApplication? { open.first { $0.bundleIdentifier == id } }
    private static var cached: (at: Date, list: [[String: Any]])?, changed = Date.distantPast, watching = false
    static func list() -> [[String: Any]] {
        if !watching {
            watching = true
            for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification, NSWorkspace.didActivateApplicationNotification,
                         NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification] {
                NSWorkspace.shared.notificationCenter.addObserver(forName: name, object: nil, queue: .main) { _ in changed = Date() }
            }
        }
        // not trusted right after a change, when an app's own state can still be the old one; a changed activation policy has no notification
        if let cached, cached.at > changed.addingTimeInterval(0.5), Date().timeIntervalSince(cached.at) < 30 { return cached.list }
        let list: [[String: Any]] = open.map { ["id": $0.bundleIdentifier!, "name": $0.localizedName ?? $0.bundleIdentifier!, "active": $0.isActive, "hidden": $0.isHidden] }
        cached = (Date(), list)
        return list
    }
    static func png(_ id: String) -> Data? { app(id)?.bundleURL.flatMap { ShortcutIcons.png($0) } }
    /// Like a click in the Dock: an app without windows opens one. Only an app that is already open.
    static func show(_ id: String, _ done: @escaping (Bool) -> Void) {
        guard let url = app(id)?.bundleURL else { return done(false) }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, error in done(error == nil) }
    }
}

/// The installed apps for the All apps widget, by bundle id: the phone never names a path. Main thread only.
enum Apps {
    private static var cached: (at: Date, list: [(id: String, name: String, url: URL)])?
    static func list() -> [(id: String, name: String, url: URL)] {
        if let cached, Date().timeIntervalSince(cached.at) < 60 { return cached.list }
        let fm = FileManager.default, home = fm.homeDirectoryForCurrentUser.path
        var seen = Set<String>(), list: [(id: String, name: String, url: URL)] = []
        for dir in ["/Applications", "/Applications/Utilities", "/System/Applications", "/System/Applications/Utilities", home + "/Applications"] {
            for file in (try? fm.contentsOfDirectory(atPath: dir)) ?? [] where file.hasSuffix(".app") {
                let url = URL(fileURLWithPath: dir).appendingPathComponent(file)
                guard let id = Bundle(url: url)?.bundleIdentifier, seen.insert(id).inserted else { continue }
                list.append((id, (fm.displayName(atPath: url.path) as NSString).deletingPathExtension, url))
            }
        }
        list.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        cached = (Date(), list)
        return list
    }
    static func png(_ id: String) -> Data? { list().first { $0.id == id }.flatMap { ShortcutIcons.png($0.url) } }
    static func open(_ id: String, _ done: @escaping (Bool) -> Void) {
        guard let url = list().first(where: { $0.id == id })?.url else { return done(false) }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration()) { _, error in done(error == nil) }
    }
}

/// Runs a shortcut by id. Never through a shell; "args" is a list, so nothing is split or expanded.
enum Shortcuts {
    /// nil when it ran. The reason stays short: it goes to the phone and must not carry the command.
    static func execute(_ id: String) -> String? {
        guard let s = Config.shortcuts().first(where: { $0["id"] as? String == id }), let cmd = s["cmd"] as? String else { return "unknown shortcut" }
        let failed = "The shortcut failed."
        if cmd.hasPrefix("builtin:") { return builtin(String(cmd.dropFirst(8))).map { $0 ? nil : failed } ?? "not supported" }
        if cmd.hasPrefix("https://") || cmd.hasPrefix("http://") {
            guard let url = URL(string: cmd) else { return failed }
            return NSWorkspace.shared.open(url) ? nil : failed
        }
        guard cmd.hasPrefix("/") else { return failed }
        if let opened = NewWindow.open(s) { return opened ? nil : failed }
        let p = Process()
        p.executableURL = URL(fileURLWithPath: cmd)
        p.arguments = s["args"] as? [String] ?? []
        p.standardOutput = FileHandle.nullDevice
        p.standardError = FileHandle.nullDevice
        p.standardInput = FileHandle.nullDevice
        do { try p.run(); return nil } catch { return failed }
    }

    /// Whether it worked; nil for a builtin this app does not have.
    static func builtin(_ name: String) -> Bool? {
        switch name {
        case "mute": return Audio.toggleMute()
        case "monitor-off": return (try? run("/usr/bin/pmset", ["displaysleepnow"])) != nil
        case "lock":
            // the only way to lock at once without a permission; private, so it is looked up and may be missing
            guard let lib = dlopen("/System/Library/PrivateFrameworks/login.framework/login", RTLD_NOW), let f = dlsym(lib, "SACLockScreenImmediate") else { return false }
            typealias Lock = @convention(c) () -> Int32
            return unsafeBitCast(f, to: Lock.self)() == 0
        default: return nil
        }
    }
}

/// A shortcut that opens an app which is already running asks it for a new window, as its own File › New Window would.
/// Apps not listed here are only brought forward.
enum NewWindow {
    private static let scripts: [String: String] = [
        "com.apple.finder": "make new Finder window", "com.apple.Terminal": "do script \"\"", "com.apple.Safari": "make new document",
        "com.google.Chrome": "make new window", "com.googlecode.iterm2": "create window with default profile",
    ]
    /// Electron apps pass a second launch's arguments to the one running, which opens a window for them.
    private static let electron: Set<String> = ["com.microsoft.VSCode", "com.microsoft.VSCodeInsiders", "com.todesktop.230313mzl4w4u92"] // the last is Cursor

    /// nil when the shortcut is not "open" with just an app, or that app is not running.
    static func open(_ s: [String: Any]) -> Bool? {
        guard (s["args"] as? [String])?.count == 2, let url = ShortcutIcons.app(s), let id = Bundle(url: url)?.bundleIdentifier,
              !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty else { return nil }
        if let body = scripts[id] {
            return DispatchQueue.main.sync {
                var error: NSDictionary?
                NSAppleScript(source: "tell application id \"\(id)\"\n\(body)\nactivate\nend tell")?.executeAndReturnError(&error)
                return error == nil
            }
        }
        guard electron.contains(id) else { return nil }
        let config = NSWorkspace.OpenConfiguration()
        config.createsNewApplicationInstance = true
        config.arguments = ["--new-window"]
        let done = DispatchSemaphore(value: 0)
        nonisolated(unsafe) var ok = false
        NSWorkspace.shared.openApplication(at: url, configuration: config) { _, error in ok = error == nil; done.signal() }
        return done.wait(timeout: .now() + 10) == .success && ok
    }
}

/// Processes grouped by name, from ps (at most every 2 s, only while the phone asks).
final class Processes {
    struct Row { let pid: Int32, uid: UInt32, cpu: Double, mem: Double, name: String }
    static let protected: Set<String> = ["kernel_task", "launchd", "WindowServer", "loginwindow", "Dock", "Finder", "SystemUIServer", "coreaudiod",
                                         "mds", "mds_stores", "cfprefsd", "distnoted", "ControlCenter", "NotificationCenter", "PhoneBoxMac", "adb"]
    private let lock = NSLock()
    private var cached: (rows: [Row], at: Date) = ([], .distantPast)

    static func parse(_ out: String, cores: Double) -> [Row] {
        out.split(separator: "\n").compactMap { line in
            let f = line.split(separator: " ", maxSplits: 4, omittingEmptySubsequences: true)
            guard f.count == 5, let pid = Int32(f[0]), let uid = UInt32(f[1]), let cpu = Double(f[2]), let rss = Double(f[3]) else { return nil }
            return Row(pid: pid, uid: uid, cpu: cpu / cores, mem: rss / 1024, name: (String(f[4]) as NSString).lastPathComponent)
        }
    }
    func rows(fresh: Bool = false) -> [Row] {
        lock.lock(); defer { lock.unlock() }
        if fresh || Date().timeIntervalSince(cached.at) > 2 {
            // ps prints decimals with the locale's comma otherwise
            let out = (try? run("/usr/bin/env", ["LC_ALL=C", "/bin/ps", "-axo", "pid=,uid=,pcpu=,rss=,comm="])) ?? ""
            cached = (Self.parse(out, cores: Double(ProcessInfo.processInfo.activeProcessorCount)), Date())
        }
        return cached.rows
    }
    static func locked(_ r: Row) -> Bool { r.uid != getuid() || r.pid == getpid() || protected.contains(r.name) }

    func groups(top: Int) -> [String: Any] {
        let all = rows()
        let groups = Dictionary(grouping: all, by: \.name).map { name, list -> [String: Any] in
            ["name": name, "title": name, "count": list.count, "cpu": (list.reduce(0) { $0 + $1.cpu } * 10).rounded() / 10,
             "memMb": list.reduce(0) { $0 + $1.mem }.rounded(), "locked": list.contains(where: Self.locked), "hasIcon": false]
        }.sorted { ($0["cpu"] as! Double, $0["memMb"] as! Double) > ($1["cpu"] as! Double, $1["memMb"] as! Double) }
        return ["total": all.count, "groupCount": groups.count, "groups": Array(groups.prefix(min(200, max(1, top))))]
    }
    func detail(_ name: String) -> [String: Any] {
        let list = rows().filter { $0.name == name }
        return ["name": name, "title": name, "locked": list.contains(where: Self.locked),
                "instances": list.map { ["pid": Int($0.pid), "cpu": ($0.cpu * 10).rounded() / 10, "memMb": $0.mem.rounded(), "locked": Self.locked($0)] as [String: Any] }]
    }
    /// SIGTERM, so the app can save. Looked up afresh: a pid may have been reused since the list was shown.
    func end(name: String?, pid: Int32?) -> [String: Any] {
        let list = rows(fresh: true).filter { pid != nil ? $0.pid == pid : $0.name == name }
        let allowed = list.filter { !Self.locked($0) }
        let ended = allowed.filter { kill($0.pid, SIGTERM) == 0 }.count
        var r: [String: Any] = ["killed": ended, "failed": list.count - ended]
        if ended == 0 { r["error"] = list.isEmpty ? "not running" : "protected" }
        return r
    }
}

/// Batteries of Bluetooth devices. system_profiler is slow, so a reading is kept for two minutes.
final class Batteries {
    private let lock = NSLock()
    private var cached: (list: [[String: Any]], at: Date) = ([], .distantPast)

    func snapshot() -> [[String: Any]] {
        lock.lock(); defer { lock.unlock() }
        if Date().timeIntervalSince(cached.at) > 120 {
            let out = (try? run("/usr/sbin/system_profiler", ["SPBluetoothDataType", "-json"], timeout: 10)) ?? ""
            cached = (Self.parse(Data(out.utf8)), Date())
        }
        return cached.list
    }
    static func parse(_ data: Data) -> [[String: Any]] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let sections = root["SPBluetoothDataType"] as? [[String: Any]] else { return [] }
        return sections.flatMap { $0["device_connected"] as? [[String: Any]] ?? [] }.flatMap { $0 }.compactMap { name, value in
            guard let d = value as? [String: Any] else { return nil }
            let levels = ["device_batteryLevelMain", "device_batteryLevelLeft", "device_batteryLevelRight"].compactMap { key in
                (d[key] as? String).flatMap { Int($0.trimmingCharacters(in: CharacterSet(charactersIn: "% "))) }
            }
            return levels.min().map { ["name": name, "level": $0, "kind": kind(name)] }
        }
    }
    private static func kind(_ name: String) -> String {
        let n = name.lowercased()
        if ["airpods", "buds", "headphone", "headset", "beats", "bose", "jabra"].contains(where: n.contains) { return "headphones" }
        if ["mouse", "trackpad"].contains(where: n.contains) { return "mouse" }
        if n.contains("keyboard") { return "keyboard" }
        return "other"
    }
}

/// Running Claude Code sessions, from the status files it writes. Only the folder name and the status leave the Mac:
/// session names can come from prompts.
enum Sessions {
    static func snapshot() -> [[String: Any]] {
        let dir = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/sessions")
        let files = (try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "json" }.compactMap { url in
            guard let data = try? Data(contentsOf: url), let r = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let pid = r["pid"] as? Int, pid > 0, let pid32 = Int32(exactly: pid), kill(pid32, 0) == 0 else { return nil }
            let project = ((r["cwd"] as? String ?? "") as NSString).lastPathComponent
            var s: [String: Any] = ["id": "claude:" + (r["sessionId"] as? String ?? String(pid)), "tool": "claude", "name": project, "project": project,
                                    "status": r["status"] as? String ?? "idle", "since": r["statusUpdatedAt"] ?? r["updatedAt"] ?? 0,
                                    "startedAt": r["startedAt"] ?? 0, "pid": pid]
            if let waiting = r["waitingFor"] as? String { s["waitingFor"] = waiting }
            return s
        }
    }
}

extension Array { subscript(safe i: Int) -> Element? { indices.contains(i) ? self[i] : nil } }
