import Foundation

/// Linux servers over SSH, Zenith-style: CPU with its history, memory, swap, disks, network, load, uptime and the top
/// processes. Hosts are ssh names from Settings › Server, so ~/.ssh/config and the user's keys apply; nothing is
/// installed on the servers. A host is read only when a panel asks, at most every 2.5 s.
final class Servers {
    static var hosts: [String] {
        (UserDefaults.standard.string(forKey: "servers") ?? "").split(whereSeparator: { $0 == "\n" || $0 == "," || $0 == " " })
            .map(String.init).filter(valid)
    }
    /// An ssh destination, never an option: "-oProxyCommand=…" must not reach ssh's command line.
    static func valid(_ host: String) -> Bool {
        !host.hasPrefix("-") && (1...255).contains(host.count) && host.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || "._-@".contains($0)) }
    }

    static let script = "head -1 /proc/stat; echo @@; cat /proc/meminfo; echo @@; cat /proc/loadavg; echo @@; cat /proc/uptime; echo @@; "
        + "cat /proc/net/dev; echo @@; df -kP 2>/dev/null; echo @@; ps -eo pcpu,pmem,comm --sort=-pcpu 2>/dev/null | head -6; echo @@; "
        + "nproc 2>/dev/null; echo @@; hostname"

    struct Sample { var cpu: (busy: Int, total: Int); var net: (rx: Int, tx: Int); var view: [String: Any] }

    private var views: [String: [String: Any]] = [:], last: [String: Sample] = [:], history: [String: [Double]] = [:]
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
        let sample = out.flatMap(Self.parse)
        lock.lock(); defer { lock.unlock() }
        busy.remove(host)
        guard Self.hosts.contains(host) else { return }
        guard let sample else {
            var v = views[host] ?? ["host": host]
            v["ok"] = false; v["error"] = out == nil ? "SSH non raggiungibile" : "Non è un server Linux"
            views[host] = v; return
        }
        var v = sample.view
        v["host"] = host; v["ok"] = true; v["updated"] = Int(Date().timeIntervalSince1970 * 1000)
        if let prev = last[host], let at = views[host]?["updated"] as? Int {
            let dt = max(0.5, Double(v["updated"] as! Int - at) / 1000), total = sample.cpu.total - prev.cpu.total
            let cpu = total > 0 ? Double(sample.cpu.busy - prev.cpu.busy) / Double(total) * 100 : 0
            v["cpu"] = min(100, max(0, cpu))
            v["rx"] = max(0, Double(sample.net.rx - prev.net.rx) / dt); v["tx"] = max(0, Double(sample.net.tx - prev.net.tx) / dt)
            history[host] = Array(((history[host] ?? []) + [min(100, max(0, cpu))]).suffix(60))
        }
        v["cpuHist"] = history[host] ?? []
        last[host] = sample; views[host] = v
    }

    static func parse(_ text: String) -> Sample? {
        let s = text.components(separatedBy: "@@\n")
        guard s.count >= 9 else { return nil }
        let num = { (x: Substring) in Int(x) ?? 0 }
        let stat = s[0].split(separator: " ").dropFirst().map(num)
        guard stat.count >= 4 else { return nil }
        let total = stat.prefix(8).reduce(0, +), idle = stat[3] + (stat.count > 4 ? stat[4] : 0)
        var mem: [String: Int] = [:]
        for line in s[1].split(separator: "\n") {
            let p = line.split(whereSeparator: { $0 == ":" || $0 == " " })
            if p.count >= 2 { mem[String(p[0])] = num(p[1]) * 1024 }
        }
        let load = s[2].split(separator: " ").prefix(3).map { Double($0) ?? 0 }
        let uptime = Double(s[3].split(separator: " ").first ?? "") ?? 0
        var rx = 0, tx = 0
        for line in s[4].split(separator: "\n") where line.contains(":") {
            let p = line.split(separator: ":", maxSplits: 1)
            guard p[0].trimmingCharacters(in: .whitespaces) != "lo", p.count == 2 else { continue }
            let f = p[1].split(separator: " ").map(num)
            if f.count >= 9 { rx += f[0]; tx += f[8] }
        }
        var seen = Set<String>(), disks: [[String: Any]] = []
        for line in s[5].split(separator: "\n").dropFirst() {
            let f = line.split(separator: " ")
            guard f.count >= 6, f[0].hasPrefix("/dev/") || f[5] == "/", seen.insert(String(f[0])).inserted, !f[5].hasPrefix("/boot"),
                  !f[5].hasPrefix("/snap") else { continue }
            // OpenMediaVault mounts data disks at /srv/dev-disk-by-uuid-…: the device (md0, sdb1) says more
            let mount = f[5...].joined(separator: " "), label = mount.contains("/dev-disk-by-") ? (String(f[0]) as NSString).lastPathComponent : mount
            disks.append(["mount": label, "used": num(f[2]) * 1024, "total": num(f[1]) * 1024])
        }
        let procs: [[String: Any]] = s[6].split(separator: "\n").dropFirst().compactMap { line in
            let f = line.split(separator: " ", maxSplits: 2)
            guard f.count == 3 else { return nil }
            return ["name": String(f[2]), "cpu": Double(f[0]) ?? 0, "mem": Double(f[1]) ?? 0]
        }
        let memTotal = mem["MemTotal"] ?? 0, swapTotal = mem["SwapTotal"] ?? 0
        let view: [String: Any] = [
            "name": s[8].trimmingCharacters(in: .whitespacesAndNewlines), "cores": Int(s[7].trimmingCharacters(in: .whitespacesAndNewlines)) ?? 0,
            "mem": [memTotal - (mem["MemAvailable"] ?? mem["MemFree"] ?? 0), memTotal], "swap": [swapTotal - (mem["SwapFree"] ?? 0), swapTotal],
            "load": load, "uptime": uptime, "disks": disks, "procs": procs]
        return Sample(cpu: (total - idle, total), net: (rx, tx), view: view)
    }
}
