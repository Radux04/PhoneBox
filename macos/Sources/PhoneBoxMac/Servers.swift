import Foundation

/// Linux servers over SSH for a btop / Zenith-like widget: CPU per core with its history, model and temperature, memory,
/// swap, disks, network with its history, load, uptime and a process table. Hosts are ssh names from Settings › Server,
/// so ~/.ssh/config and the user's keys apply; nothing is installed on the servers. A host is read only when a panel
/// asks, at most every 2.5 s.
final class Servers {
    static var hosts: [String] {
        (UserDefaults.standard.string(forKey: "servers") ?? "").split(whereSeparator: { $0 == "\n" || $0 == "," || $0 == " " })
            .map(String.init).filter(valid)
    }
    /// An ssh destination, never an option: "-oProxyCommand=…" must not reach ssh's command line.
    static func valid(_ host: String) -> Bool {
        !host.hasPrefix("-") && (1...255).contains(host.count) && host.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-@".contains($0)) }
    }

    /// Read-only, and every part may be missing (busybox ps, no hwmon): the parser takes what is there.
    static let script = "grep '^cpu' /proc/stat; echo @@; cat /proc/meminfo; echo @@; cat /proc/loadavg; echo @@; cat /proc/uptime; echo @@; "
        + "cat /proc/net/dev; echo @@; df -kP 2>/dev/null; echo @@; "
        + "ps -eo pid,user:16,pcpu,pmem,rss,comm --sort=-pcpu 2>/dev/null | head -31; echo @@; nproc 2>/dev/null; echo @@; hostname; echo @@; "
        + "grep -m1 'model name' /proc/cpuinfo 2>/dev/null; echo @@; uname -r; echo @@; "
        + "for d in /sys/class/hwmon/hwmon*; do case $(cat $d/name 2>/dev/null) in coretemp|k10temp|zenpower|cpu_thermal|soc_thermal) cat $d/temp1_input; break;; esac; done 2>/dev/null"

    struct Sample { var cpu: [(busy: Int, total: Int)]; var net: (rx: Int, tx: Int); var view: [String: Any] }
    private struct History { var cpu: [Double] = [], rx: [Double] = [], tx: [Double] = [], mem: [Double] = [] }

    private var views: [String: [String: Any]] = [:], last: [String: (sample: Sample, at: Date)] = [:], history: [String: History] = [:]
    private var asked: [String: Date] = [:], busy = Set<String>()
    private let lock = NSLock()

    func snapshot() -> [String: Any] {
        let hosts = Self.hosts
        lock.lock(); defer { lock.unlock() }
        for host in hosts where !busy.contains(host) && Date().timeIntervalSince(asked[host] ?? .distantPast) >= 2.5 {
            busy.insert(host); asked[host] = Date()
            DispatchQueue.global().async { self.poll(host) }
        }
        for gone in Set(views.keys).subtracting(hosts) { views[gone] = nil; last[gone] = nil; history[gone] = nil }
        return ["hosts": hosts.map { views[$0] ?? ["host": $0] }]
    }

    private func poll(_ host: String) {
        // shortcut: a new ssh connection per reading; ControlPersist's master keeps the output pipe open, so run() would
        // wait for it. Start a master on its own (ssh -fNM, output to /dev/null) if the handshakes ever cost too much.
        let out = try? run("/usr/bin/ssh", ["-o", "BatchMode=yes", "-o", "ConnectTimeout=5", "--", host, Self.script], timeout: 12)
        let sample = out.flatMap(Self.parse), now = Date()
        lock.lock(); defer { lock.unlock() }
        busy.remove(host)
        guard Self.hosts.contains(host) else { return }
        guard let sample else {
            var v = views[host] ?? ["host": host]
            v["ok"] = false; v["error"] = out == nil ? "SSH non raggiungibile" : "Non è un server Linux"
            views[host] = v; return
        }
        var v = sample.view, h = history[host] ?? History()
        v["host"] = host; v["ok"] = true; v["updated"] = Int(now.timeIntervalSince1970 * 1000)
        if let prev = last[host] {
            let dt = max(0.5, now.timeIntervalSince(prev.at))
            let pct = zip(sample.cpu, prev.sample.cpu).map { n, o in
                n.total > o.total ? min(100, max(0, Double(n.busy - o.busy) / Double(n.total - o.total) * 100)) : 0 }
            v["cpu"] = pct.first ?? 0; v["cores"] = Array(pct.dropFirst())
            let rx = max(0, Double(sample.net.rx - prev.sample.net.rx) / dt), tx = max(0, Double(sample.net.tx - prev.sample.net.tx) / dt)
            v["rx"] = rx; v["tx"] = tx
            h.cpu = Array((h.cpu + [pct.first ?? 0]).suffix(90)); h.rx = Array((h.rx + [rx]).suffix(90)); h.tx = Array((h.tx + [tx]).suffix(90))
        }
        if let mem = v["mem"] as? [String: Int], let total = mem["total"], total > 0 {
            h.mem = Array((h.mem + [Double(mem["used"] ?? 0) / Double(total) * 100]).suffix(90))
        }
        v["hist"] = ["cpu": h.cpu, "rx": h.rx, "tx": h.tx, "mem": h.mem]
        history[host] = h; last[host] = (sample, now); views[host] = v
    }

    static func parse(_ text: String) -> Sample? {
        let s = text.components(separatedBy: "@@\n")
        guard s.count >= 9 else { return nil }
        let num = { (x: Substring) in Int(x) ?? 0 }
        let lines = { (i: Int) in i < s.count ? s[i].split(separator: "\n") : [] }
        let trimmed = { (i: Int) in i < s.count ? s[i].trimmingCharacters(in: .whitespacesAndNewlines) : "" }
        // cpu, then cpu0…cpuN: busy and total jiffies, idle counting iowait
        let cpu: [(busy: Int, total: Int)] = lines(0).compactMap { line in
            let f = line.split(separator: " ").dropFirst().map(num)
            guard f.count >= 4 else { return nil }
            let total = f.prefix(8).reduce(0, +), idle = f[3] + (f.count > 4 ? f[4] : 0)
            return (total - idle, total)
        }
        guard !cpu.isEmpty else { return nil }
        var mem: [String: Int] = [:]
        for line in lines(1) {
            let p = line.split(whereSeparator: { $0 == ":" || $0 == " " })
            if p.count >= 2 { mem[String(p[0])] = num(p[1]) * 1024 }
        }
        let load = s[2].split(separator: " ").prefix(3).map { Double($0) ?? 0 }
        let uptime = Double(s[3].split(separator: " ").first ?? "") ?? 0
        var rx = 0, tx = 0
        for line in lines(4) where line.contains(":") {
            let p = line.split(separator: ":", maxSplits: 1)
            guard p.count == 2, p[0].trimmingCharacters(in: .whitespaces) != "lo" else { continue }
            let f = p[1].split(separator: " ").map(num)
            if f.count >= 9 { rx += f[0]; tx += f[8] }
        }
        var seen = Set<String>(), disks: [[String: Any]] = []
        for line in lines(5).dropFirst() {
            let f = line.split(separator: " ")
            guard f.count >= 6, f[0].hasPrefix("/dev/") || f[5] == "/", seen.insert(String(f[0])).inserted, !f[5].hasPrefix("/boot"),
                  !f[5].hasPrefix("/snap") else { continue }
            // OpenMediaVault mounts data disks at /srv/dev-disk-by-uuid-…: the device (md0, sdb1) says more
            let mount = f[5...].joined(separator: " "), label = mount.contains("/dev-disk-by-") ? (String(f[0]) as NSString).lastPathComponent : mount
            disks.append(["mount": label, "used": num(f[2]) * 1024, "total": num(f[1]) * 1024])
        }
        let procs: [[String: Any]] = lines(6).dropFirst().compactMap { line in
            let f = line.split(separator: " ", maxSplits: 5)
            guard f.count == 6, let pid = Int(f[0]) else { return nil }
            guard f[5] != "ps" else { return nil } // the reading itself
            return ["pid": pid, "user": String(f[1]), "cpu": Double(f[2]) ?? 0, "mem": Double(f[3]) ?? 0, "rss": num(f[4]) * 1024, "name": String(f[5])]
        }
        let total = mem["MemTotal"] ?? 0, avail = mem["MemAvailable"] ?? mem["MemFree"] ?? 0, swap = mem["SwapTotal"] ?? 0
        let model = trimmed(9).split(separator: ":", maxSplits: 1).last.map { $0.trimmingCharacters(in: .whitespaces) } ?? ""
        var view: [String: Any] = [
            "name": trimmed(8), "ncpu": Int(trimmed(7)) ?? max(1, cpu.count - 1), "model": model, "kernel": trimmed(10),
            "mem": ["total": total, "used": total - avail, "avail": avail, "free": mem["MemFree"] ?? 0,
                    "cached": (mem["Cached"] ?? 0) + (mem["Buffers"] ?? 0) + (mem["SReclaimable"] ?? 0)],
            "swap": [swap - (mem["SwapFree"] ?? 0), swap], "load": load, "uptime": uptime, "disks": disks, "procs": procs]
        if let milli = Int(trimmed(11)), milli > 0 { view["temp"] = Double(milli) / 1000 }
        return Sample(cpu: cpu, net: (rx, tx), view: view)
    }
}
