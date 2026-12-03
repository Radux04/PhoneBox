import AppKit
import ServiceManagement
import SwiftUI

@MainActor
final class Agent: NSObject, NSApplicationDelegate, ObservableObject {
    @Published var status = "Avvio…"
    @Published var wifiOn = Wifi.enabled
    @Published var wifiStatus = ""
    @Published var loginOn = SMAppService.mainApp.status == .enabled
    private let stats = Stats()
    private(set) lazy var server = Server(stats: stats)
    private var usb: UsbLink?
    private var signals: [DispatchSourceSignal] = []
    private let screen = ScreenWatch()
    let updater = Updater()
    @Published var updateStatus = ""

    func applicationDidFinishLaunching(_ notification: Notification) {
        for number in [SIGTERM, SIGINT] {
            signal(number, SIG_IGN)
            let source = DispatchSource.makeSignalSource(signal: number, queue: .main)
            source.setEventHandler { NSApp.terminate(nil) }
            source.resume()
            signals.append(source)
        }
        updater.onStatus = { [weak self] text in self?.updateStatus = text; if !text.isEmpty { NSLog("PhoneBox: %@", text) } }
        updater.start()
        screen.start()
        do {
            try Config.prepare()
            try HookSocket.serve(server.approvals)
            let identity = try Identity.load()
            stats.start()
            try server.start(identity) { result in
                DispatchQueue.main.async { self.listening(result, identity.pin) }
            }
        } catch { status = "Errore: \(error)" }
    }

    private func listening(_ result: Result<UInt16, Error>, _ pin: String) {
        switch result {
        case .failure(let error): status = "Errore: \(error)"
        case .success(let port):
            guard usb == nil else { return }
            let link = UsbLink(keys: server.keys, pin: pin, port: port)
            let server = server
            link.onStatus = { text in
                let shown = server.phoneActive ? text + " · pannello attivo" : text
                DispatchQueue.main.async { if self.status != shown { self.status = shown; NSLog("PhoneBox: %@", shown) } }
            }
            usb = link
            link.start()
            if Wifi.enabled { setWifi(true) }
        }
    }

    var pinCheck: String { let p = server.pin.uppercased(); return p.prefix(4) + " " + p.dropFirst(4).prefix(4) }
    func startPairing() -> String { Wifi.link(pc: server.host, pin: server.pin, code: server.codes.start()) }
    func cancelPairing() { server.codes.cancel() }
    func setWifi(_ on: Bool) {
        Wifi.enabled = on
        wifiOn = on
        wifiStatus = ""
        do {
            try server.setWifi(on) { result in
                DispatchQueue.main.async {
                    switch result {
                    case .success(let port): self.wifiStatus = Wifi.addresses().map { "\($0):\(port)" }.joined(separator: ", ")
                    case .failure(let error): self.wifiStatus = "Errore: \(error.localizedDescription)"
                    }
                }
            }
        } catch { wifiStatus = "Errore: \(error.localizedDescription)" }
    }

    @Published var aiError: String?
    func flag(_ key: String) -> Bool { UserDefaults.standard.bool(forKey: key) }
    func set(_ key: String, _ on: Bool) { objectWillChange.send(); UserDefaults.standard.set(on, forKey: key) }
    func setApprovals(_ on: Bool) {
        // off first, so nothing is asked while the hooks go away
        if !on { set("approvals", false) }
        do { try ClaudeHook.configure(install: on); set("approvals", on); aiError = nil } catch { aiError = "\(error)" }
    }
    func setCalendar(_ on: Bool) {
        guard on else { return set("calendar", false) }
        server.calendars.request { ok in
            self.set("calendar", ok)
            self.aiError = ok ? nil : "Consenti l'accesso in Impostazioni di Sistema › Privacy › Calendari"
        }
    }

    func applicationWillTerminate(_ notification: Notification) { usb?.stop() }

    func toggleLogin() {
        do { if loginOn { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() } }
        catch { status = "Avvio al login: \(error.localizedDescription)" }
        loginOn = SMAppService.mainApp.status == .enabled
    }
}

struct PhoneBoxMac: App {
    @NSApplicationDelegateAdaptor(Agent.self) private var agent

    var body: some Scene {
        MenuBarExtra("PhoneBox", systemImage: "iphone") { MenuContent(agent: agent) }
        Window("Gestore pagine", id: "editor") { EditorView(server: agent.server) }.defaultSize(width: 1240, height: 680).keyboardShortcut(nil).defaultLaunchBehavior(.suppressed)
        Settings { SettingsView(agent: agent) }
    }
}

private struct MenuContent: View {
    @ObservedObject var agent: Agent
    @Environment(\.openSettings) private var openSettings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(agent.status)
        Divider()
        Button("Gestore pagine…", systemImage: "square.grid.2x2") { NSApp.activate(); openWindow(id: "editor") }
        Button("Impostazioni…", systemImage: "gearshape") { NSApp.activate(); openSettings() }
        Button("Apri configurazione…", systemImage: "doc.text") { NSWorkspace.shared.open(Paths.config) }
        Button("Cerca aggiornamenti…", systemImage: "arrow.triangle.2.circlepath") { agent.updater.check(quiet: false) }
        Toggle("Aggiorna automaticamente", isOn: Binding(get: { agent.flag("autoUpdate") }, set: { agent.set("autoUpdate", $0) }))
        Text(agent.updateStatus.isEmpty ? "Versione \(Updater.current)" : agent.updateStatus)
        Divider()
        Toggle("Apri al login", isOn: Binding(get: { agent.loginOn }, set: { _ in agent.toggleLogin() }))
        Divider()
        Button("Esci") { NSApp.terminate(nil) }
    }
}
