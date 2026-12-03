import Foundation
import IOKit

/// CPU, memory, network, disk and GPU readings, sampled once a second while a panel asks for them.
final class Stats {
    private let lock = NSLock()
    private let runId = UUID().uuidString
    private let cpuName = Stats.sysctlString("machdep.cpu.brand_string") ?? "CPU"
    private var snapshot: [String: Any]?
    private var ticks: [UInt32]?
    private var net: [String: (down: UInt32, up: UInt32)] = [:]
    private var sampledAt: TimeInterval = 0
    private var seq = 0
    private let queue = DispatchQueue(label: "stats")
    private var timer: DispatchSourceTimer?
    private var asked: TimeInterval = 0
    private var disk: (at: TimeInterval, list: [[String: Any]])?

    /// The last reading; the first call after a pause starts the sampling again and has none yet.
    var current: [String: Any]? {
        lock.lock(); defer { lock.unlock() }
        asked = ProcessInfo.processInfo.systemUptime
        if timer == nil {
            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now(), repeating: 1, leeway: .milliseconds(50))
            t.setEventHandler { [weak self] in self?.tick() }
            timer = t
            t.resume()
        }
        return snapshot
    }

    private func tick() {
        lock.lock()
        if ProcessInfo.processInfo.systemUptime - asked > 5 {
            timer?.cancel()
            timer = nil
            snapshot = nil
            // the next reading must not measure from before the pause: the 32-bit network counters wrap
            ticks = nil; net = [:]; sampledAt = 0
            lock.unlock()
            return
        }
        lock.unlock()
        sample()
    }

    private func sample() {
        let now = ProcessInfo.processInfo.systemUptime
        let seconds = now - sampledAt
        let first = sampledAt == 0
        sampledAt = now
        let (down, up) = network()
        seq += 1
        let memory = Stats.memory()
        if now - (disk?.at ?? -.infinity) > 60 { disk = (now, Stats.disks()) } // a slow call, and free space moves slowly
        var s: [String: Any] = [
            "cpuName": cpuName, "ramUsedGb": memory.used / 1_073_741_824, "ramTotalGb": memory.total / 1_073_741_824,
            "netDownBps": first ? 0 : Double(down) / seconds, "netUpBps": first ? 0 : Double(up) / seconds,
            "disks": disk?.list ?? [], "uptimeSec": Stats.uptime(), "seq": seq, "runId": runId,
        ]
        if let cpu = cpu() { s["cpu"] = cpu }
        if let util = Stats.gpuUtil() {
            let gpu: [String: Any] = ["name": cpuName, "util": util, "integrated": true, "vendor": "apple"]
            s["gpu"] = gpu
            s["gpus"] = [gpu]
        }
        lock.lock(); snapshot = s; lock.unlock()
    }

    static func load(from a: [UInt32], to b: [UInt32]) -> Double? {
        let d = zip(a, b).map { UInt64($1 &- $0) } // user, system, idle, nice; the counters wrap
        let total = d.reduce(0, +)
        return total == 0 ? nil : Double(total - d[2]) / Double(total) * 100
    }

    private func cpu() -> Double? {
        var info = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info>.size / MemoryLayout<integer_t>.size)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        let ok = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count) }
        }
        guard ok == KERN_SUCCESS else { return nil }
        let t = info.cpu_ticks
        let now = [t.0, t.1, t.2, t.3]
        defer { ticks = now }
        return ticks.flatMap { Stats.load(from: $0, to: now) }
    }

    private static func memory() -> (used: Double, total: Double) {
        var vm = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)
        let host = mach_host_self()
        defer { mach_port_deallocate(mach_task_self_, host) }
        _ = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(host, HOST_VM_INFO64, $0, &count) }
        }
        let app = max(0, Double(vm.internal_page_count) - Double(vm.purgeable_count))
        return ((app + Double(vm.wire_count) + Double(vm.compressor_page_count)) * Double(getpagesize()), Double(ProcessInfo.processInfo.physicalMemory))
    }

    /// Bytes since the last call on the physical interfaces (en*), without VPN or bridge interfaces that repeat them.
    private func network() -> (UInt64, UInt64) {
        var list: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&list) == 0 else { return (0, 0) }
        defer { freeifaddrs(list) }
        var down: UInt64 = 0, up: UInt64 = 0
        var next = list
        while let item = next?.pointee {
            next = item.ifa_next
            let name = String(cString: item.ifa_name)
            guard name.hasPrefix("en"), let addr = item.ifa_addr, addr.pointee.sa_family == UInt8(AF_LINK), let raw = item.ifa_data else { continue }
            let data = raw.assumingMemoryBound(to: if_data.self).pointee
            if let old = net[name] {
                down += UInt64(data.ifi_ibytes &- old.down)
                up += UInt64(data.ifi_obytes &- old.up)
            }
            net[name] = (data.ifi_ibytes, data.ifi_obytes)
        }
        return (down, up)
    }

    private static func disks() -> [[String: Any]] {
        let keys: Set<URLResourceKey> = [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeNameKey]
        guard let v = try? URL(fileURLWithPath: "/").resourceValues(forKeys: keys), let total = v.volumeTotalCapacity,
              let free = v.volumeAvailableCapacityForImportantUsage else { return [] }
        return [["name": v.volumeName ?? "/", "usedGb": Double(Int64(total) - free) / 1e9, "totalGb": Double(total) / 1e9]]
    }

    private static func gpuUtil() -> Double? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else { return nil }
        defer { IOObjectRelease(iterator) }
        while case let entry = IOIteratorNext(iterator), entry != 0 {
            defer { IOObjectRelease(entry) }
            let p = IORegistryEntryCreateCFProperty(entry, "PerformanceStatistics" as CFString, nil, 0)?.takeRetainedValue() as? [String: Any]
            if let util = p?["Device Utilization %"] as? NSNumber { return util.doubleValue }
        }
        return nil
    }

    private static func uptime() -> Int {
        var boot = timeval(), size = MemoryLayout<timeval>.size
        return sysctlbyname("kern.boottime", &boot, &size, nil, 0) == 0 ? Int(Date().timeIntervalSince1970) - boot.tv_sec : 0
    }

    private static func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        return sysctlbyname(name, &buffer, &size, nil, 0) == 0 ? String(cString: buffer) : nil
    }
}
