import AppKit
import CoreAudio
import AudioToolbox
import CoreMediaIO

/// Every audio device, one entry per direction ("out:<uid>", "in:<uid>"), for the Control Deck's device widgets:
/// volume, mute, the default device. And whether a microphone or a camera is in use, and by which apps (On air).
enum Devices {
    private static func address(_ selector: AudioObjectPropertySelector, _ scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: kAudioObjectPropertyElementMain)
    }
    private static func get<T>(_ id: AudioObjectID, _ a: AudioObjectPropertyAddress, _ initial: T) -> T? {
        var value = initial, size = UInt32(MemoryLayout<T>.size), a = a
        return AudioObjectGetPropertyData(id, &a, 0, nil, &size, &value) == noErr ? value : nil
    }
    private static func set<T>(_ id: AudioObjectID, _ a: AudioObjectPropertyAddress, _ value: T) -> Bool {
        var value = value, a = a, settable: DarwinBoolean = false
        guard AudioObjectIsPropertySettable(id, &a, &settable) == noErr, settable.boolValue else { return false }
        return AudioObjectSetPropertyData(id, &a, 0, nil, UInt32(MemoryLayout<T>.size), &value) == noErr
    }
    private static func ids(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector) -> [AudioObjectID] {
        var a = address(selector), size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(object, &a, 0, nil, &size) == noErr, size > 0 else { return [] }
        var list = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        return AudioObjectGetPropertyData(object, &a, 0, nil, &size, &list) == noErr ? list : []
    }
    private static func string(_ id: AudioObjectID, _ selector: AudioObjectPropertySelector) -> String? {
        var a = address(selector), value: Unmanaged<CFString>?, size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, &value) == noErr else { return nil }
        return value?.takeRetainedValue() as String?
    }
    private static func channels(_ id: AudioObjectID, _ scope: AudioObjectPropertyScope) -> Int {
        var a = address(kAudioDevicePropertyStreamConfiguration, scope), size = UInt32(0)
        guard AudioObjectGetPropertyDataSize(id, &a, 0, nil, &size) == noErr, size > 0 else { return 0 }
        let raw = UnsafeMutableRawPointer.allocate(byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { raw.deallocate() }
        guard AudioObjectGetPropertyData(id, &a, 0, nil, &size, raw) == noErr else { return 0 }
        return UnsafeMutableAudioBufferListPointer(raw.assumingMemoryBound(to: AudioBufferList.self)).reduce(0) { $0 + Int($1.mNumberChannels) }
    }
    private static let system = AudioObjectID(kAudioObjectSystemObject)
    private static let volume = kAudioHardwareServiceDeviceProperty_VirtualMainVolume
    private static func scope(_ input: Bool) -> AudioObjectPropertyScope { input ? kAudioDevicePropertyScopeInput : kAudioDevicePropertyScopeOutput }
    private static func defaultDevice(_ input: Bool) -> AudioObjectID? {
        get(system, address(input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice), AudioObjectID(0)).flatMap { $0 == 0 ? nil : $0 }
    }

    /// The device of an id the panel sent back: "in:" or "out:" and the device's UID.
    private static func find(_ id: String) -> (device: AudioObjectID, input: Bool)? {
        let input = id.hasPrefix("in:")
        guard input || id.hasPrefix("out:") else { return nil }
        let uid = String(id.drop { $0 != ":" }.dropFirst())
        return ids(system, kAudioHardwarePropertyDevices).first { string($0, kAudioDevicePropertyDeviceUID) == uid && channels($0, scope(input)) > 0 }.map { ($0, input) }
    }

    static func list() -> [[String: Any]] {
        let outDefault = defaultDevice(false), inDefault = defaultDevice(true)
        return ids(system, kAudioHardwarePropertyDevices).flatMap { device -> [[String: Any]] in
            guard let uid = string(device, kAudioDevicePropertyDeviceUID) else { return [] }
            let name = string(device, kAudioObjectPropertyName) ?? uid
            return [false, true].compactMap { input in
                let count = channels(device, scope(input))
                guard count > 0 else { return nil }
                let level = get(device, address(volume, scope(input)), Float32(0))
                var a = address(volume, scope(input)), settable: DarwinBoolean = false
                let canControl = level != nil && AudioObjectIsPropertySettable(device, &a, &settable) == noErr && settable.boolValue
                return ["id": (input ? "in:" : "out:") + uid, "name": name, "direction": input ? "input" : "output",
                        "default": device == (input ? inDefault : outDefault), "volume": Int(((level ?? 0) * 100).rounded()),
                        "muted": get(device, address(kAudioDevicePropertyMute, scope(input)), UInt32(0)) == 1, "peak": 0, "channels": count, "canControl": canControl]
            }
        }
    }

    static func setVolume(_ id: String, _ level: Int) -> Bool {
        guard let d = find(id), (0...100).contains(level) else { return false }
        return set(d.device, address(volume, scope(d.input)), Float32(level) / 100)
    }
    static func muted(_ id: String) -> Bool? {
        find(id).flatMap { d in get(d.device, address(kAudioDevicePropertyMute, scope(d.input)), UInt32(0)).map { $0 == 1 } }
    }
    static func setMuted(_ id: String, _ on: Bool) -> Bool {
        guard let d = find(id) else { return false }
        return set(d.device, address(kAudioDevicePropertyMute, scope(d.input)), UInt32(on ? 1 : 0))
    }
    static func makeDefault(_ id: String) -> Bool {
        guard let d = find(id) else { return false }
        return set(system, address(d.input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice), d.device)
    }

    /// Microphone and camera in use, and the apps recording sound; nil where macOS does not say.
    static func privacy() -> [String: Any] {
        let mics = ids(system, kAudioHardwarePropertyDevices).filter { channels($0, kAudioDevicePropertyScopeInput) > 0 }
        let mic = mics.contains { get($0, address(kAudioDevicePropertyDeviceIsRunningSomewhere), UInt32(0)) == 1 }
        // the apps: the process objects that record (macOS 14.2 and later)
        let me = getpid()
        let micApps = mic ? ids(system, kAudioHardwarePropertyProcessObjectList).compactMap { p -> String? in
            guard get(p, address(kAudioProcessPropertyIsRunningInput), UInt32(0)) == 1, let pid = get(p, address(kAudioProcessPropertyPID), pid_t(0)), pid != me else { return nil }
            return NSRunningApplication(processIdentifier: pid)?.localizedName
        } : []
        var out: [String: Any] = ["mic": mic, "micApps": Array(Set(micApps)).sorted(), "cameraApps": [String]()]
        out["camera"] = camera()
        return out
    }
    private static func camera() -> Bool? {
        var a = CMIOObjectPropertyAddress(mSelector: CMIOObjectPropertySelector(kCMIOHardwarePropertyDevices), mScope: CMIOObjectPropertyScope(kCMIOObjectPropertyScopeGlobal),
                                          mElement: CMIOObjectPropertyElement(kCMIOObjectPropertyElementMain))
        var size = UInt32(0), used = UInt32(0)
        let systemObject = CMIOObjectID(kCMIOObjectSystemObject)
        guard CMIOObjectGetPropertyDataSize(systemObject, &a, 0, nil, &size) == noErr else { return nil }
        var cams = [CMIOObjectID](repeating: 0, count: Int(size) / MemoryLayout<CMIOObjectID>.size)
        guard CMIOObjectGetPropertyData(systemObject, &a, 0, nil, size, &used, &cams) == noErr else { return nil }
        a.mSelector = CMIOObjectPropertySelector(kCMIODevicePropertyDeviceIsRunningSomewhere)
        return cams.contains { cam in
            var running = UInt32(0), got = UInt32(0)
            return CMIOObjectGetPropertyData(cam, &a, 0, nil, UInt32(MemoryLayout<UInt32>.size), &got, &running) == noErr && running != 0
        }
    }
}

/// The displays and the brightness of those macOS sets itself (the built-in one, Apple displays), through the private
/// DisplayServices, looked up at run time; others (DDC/CI) show no level.
enum Displays {
    private typealias Get = @convention(c) (CGDirectDisplayID, UnsafeMutablePointer<Float>) -> Int32
    private typealias Set = @convention(c) (CGDirectDisplayID, Float) -> Int32
    private static let lib = dlopen("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices", RTLD_NOW)
    private static let getter = lib.flatMap { dlsym($0, "DisplayServicesGetBrightness") }.map { unsafeBitCast($0, to: Get.self) }
    private static let setter = lib.flatMap { dlsym($0, "DisplayServicesSetBrightness") }.map { unsafeBitCast($0, to: Set.self) }

    /// Main thread (NSScreen names).
    static func list() -> [[String: Any]] {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), count = UInt32(0)
        guard CGGetOnlineDisplayList(16, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).filter { CGDisplayMirrorsDisplay($0) == kCGNullDirectDisplay }.map { id in
            let mode = CGDisplayCopyDisplayMode(id)
            var d: [String: Any] = ["id": String(id), "width": mode?.width ?? 0, "height": mode?.height ?? 0, "hz": Int(mode?.refreshRate ?? 0),
                                    "name": NSScreen.screens.first { ($0.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value == id }?.localizedName
                                        ?? (CGDisplayIsBuiltin(id) != 0 ? "Built-in display" : "Display")]
            var level = Float(0)
            if let getter, getter(id, &level) == 0 { d["brightness"] = Int((level * 100).rounded()) }
            return d
        }
    }
    static func set(_ id: String, _ value: Int) -> Bool {
        guard let display = CGDirectDisplayID(id), (0...100).contains(value), let setter else { return false }
        return setter(display, Float(value) / 100) == 0
    }
}
