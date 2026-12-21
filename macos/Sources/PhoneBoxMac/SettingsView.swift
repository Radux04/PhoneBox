import CoreImage.CIFilterBuiltins
import SwiftUI

// @State is a macro whose plugin only ships with Xcode, so each view keeps its state in a Box.
private final class Box<T>: ObservableObject {
    @Published var v: T
    init(_ v: T) { self.v = v }
}

struct SettingsView: View {
    @ObservedObject var agent: Agent
    var body: some View {
        TabView {
            PagesView().tabItem { Label("Pagine", systemImage: "square.grid.2x2") }
            ShortcutsView().tabItem { Label("Scorciatoie", systemImage: "command") }
            DataView(agent: agent).tabItem { Label("Funzioni", systemImage: "sparkles") }
            WifiView(agent: agent).tabItem { Label("Wi-Fi", systemImage: "wifi") }
        }
        .frame(width: 620, height: 520)
    }
}

private struct PagesView: View {
    struct Row: Identifiable { let id: String, title: String; var enabled: Bool }
    @StateObject private var home = Box(true)
    @StateObject private var theme = Box("default")
    @StateObject private var rows = Box<[Row]>([])
    @StateObject private var error = Box<String?>(nil)
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Form {
            Section {
                ForEach(rows.v) { row in
                    HStack {
                        Toggle(row.title, isOn: Binding(get: { row.enabled }, set: { on in change { $0.map { p in
                            var p = p
                            if p["id"] as? String == row.id { p["enabled"] = on }
                            return p
                        } } }))
                        .toggleStyle(.checkbox)
                        Spacer()
                        Button("Sposta su", systemImage: "chevron.up") { change { Config.moved($0, row.id, -1) } }
                            .labelStyle(.iconOnly).disabled(row.id == rows.v.first?.id)
                        Button("Sposta giù", systemImage: "chevron.down") { change { Config.moved($0, row.id, 1) } }
                            .labelStyle(.iconOnly).disabled(row.id == rows.v.last?.id)
                        Button("Elimina", systemImage: "trash") { change { $0.filter { $0["id"] as? String != row.id } } }.labelStyle(.iconOnly)
                    }
                }
                .buttonStyle(.borderless)
            } header: { Text("Pagine del telefono") } footer: { Text("Togli la spunta per nascondere una pagina. Quelle dell'iPad si ordinano nel gestore pagine.") }
            HStack {
                Menu("Aggiungi pagina") {
                    ForEach(Templates.all.compactMap { $0["id"] as? String }, id: \.self) { id in
                        Button(Templates.all.first { $0["id"] as? String == id }?["title"] as? String ?? id) {
                            if let page = Templates.page(id) { change { $0 + [page] } }
                        }
                    }
                }.fixedSize()
                Spacer()
                Button("Gestore pagine…") { openWindow(id: "editor") }
            }
            Picker("Aspetto del pannello", selection: Binding(get: { theme.v }, set: { name in display { $0["theme"] = name } })) {
                Text("Predefinito").tag("default")
                Text("macOS").tag("macos")
                Text("AMOLED").tag("amoled")
                Text("Mezzanotte").tag("midnight")
                Text("Caldo").tag("warm")
                Text("Grafite").tag("graphite")
            }
            Toggle("Torna alla Home dopo 90 secondi senza tocchi", isOn: Binding(get: { home.v }, set: { on in
                // the panel reads 0 as never; another time set in config.json stays until this is switched
                display { $0["idleReturnSec"] = on ? 90 : 0 }
            }))
            if let error = error.v { Text(error).foregroundStyle(.red) }
        }
        .formStyle(.grouped)
        .onAppear(perform: load)
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in load() }
    }
    private func display(_ edit: (inout [String: Any]) -> Void) {
        do { try Config.update { c in var d = c["display"] as? [String: Any] ?? [:]; edit(&d); c["display"] = d }; error.v = nil } catch { self.error.v = "\(error)" }
        load()
    }
    private func load() {
        theme.v = (Config.json()?["display"] as? [String: Any])?["theme"] as? String ?? "default"
        home.v = ((Config.json()?["display"] as? [String: Any])?["idleReturnSec"] as? NSNumber)?.intValue ?? 90 > 0
        rows.v = Config.pages(Config.json() ?? [:]).map { Row(id: $0["id"] as? String ?? "", title: "\($0["icon"] as? String ?? "") \($0["title"] as? String ?? "")", enabled: $0["enabled"] as? Bool != false) }
    }
    private func change(_ edit: ([[String: Any]]) -> [[String: Any]]) {
        do { try Config.update { $0["pages"] = edit(Config.pages($0)) }; error.v = nil } catch { self.error.v = "\(error)" }
        load()
    }
}

private struct ShortcutsView: View {
    struct Row: Identifiable { var id: String, icon: String, label: String, cmd: String, args: String }
    @StateObject private var rows = Box<[Row]>([])
    @StateObject private var error = Box<String?>(nil)

    var body: some View {
        VStack(alignment: .leading) {
            List {
                ForEach($rows.v) { $row in
                    HStack {
                        TextField("Icona", text: $row.icon).frame(width: 44)
                        TextField("Nome", text: $row.label).frame(width: 110)
                        TextField("Comando", text: $row.cmd)
                        TextField("Argomenti, uno per riga", text: $row.args, axis: .vertical).frame(width: 120)
                        Button("Elimina", systemImage: "trash") { rows.v.removeAll { $0.id == row.id } }.labelStyle(.iconOnly)
                    }
                }
            }
            Text("Comando: https://…, un percorso completo (/usr/bin/open) o builtin:mute, builtin:lock, builtin:monitor-off.").font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Aggiungi") { rows.v.append(Row(id: "s-" + UUID().uuidString.prefix(8).lowercased(), icon: "⭐️", label: "Nuova", cmd: "", args: "")) }
                Spacer()
                Button("Salva", action: save).keyboardShortcut(.defaultAction)
            }
            if let error = error.v { Text(error).foregroundStyle(.red) }
        }
        .padding()
        .onAppear {
            rows.v = Config.shortcuts().map { Row(id: $0["id"] as? String ?? "", icon: $0["icon"] as? String ?? "", label: $0["label"] as? String ?? "",
                                                cmd: $0["cmd"] as? String ?? "", args: ($0["args"] as? [String] ?? []).joined(separator: "\n")) }
        }
    }
    private func save() {
        do {
            try Config.update { config in
                let old = config["shortcuts"] as? [[String: Any]] ?? []
                config["shortcuts"] = rows.v.map { r in
                    var s = old.first { $0["id"] as? String == r.id } ?? ["id": r.id, "color": "#4b5563"]
                    s["icon"] = r.icon
                    s["label"] = r.label
                    s["cmd"] = r.cmd.trimmingCharacters(in: .whitespaces)
                    s["args"] = r.args.split(separator: "\n").map(String.init)
                    return s
                }
            }
            error.v = nil
        } catch { self.error.v = "\(error)" }
    }
}

private struct WifiView: View {
    @ObservedObject var agent: Agent
    @StateObject private var link = Box<String?>(nil)

    var body: some View {
        Form {
            Section {
            Toggle("Consenti il collegamento via Wi-Fi", isOn: Binding(get: { agent.wifiOn }, set: { agent.setWifi($0); if !$0 { end() } }))
            if !agent.wifiStatus.isEmpty { LabeledContent("Indirizzi", value: agent.wifiStatus) }
            }
            if agent.wifiOn {
                Section("Associazione") {
                if let link = link.v, let image = Self.qr(link) {
                    Image(nsImage: image).interpolation(.none).resizable().frame(width: 230, height: 230).accessibilityLabel("Codice QR per associare il telefono").frame(maxWidth: .infinity)
                    Text("Inquadra con il telefono. Vale 5 minuti, per un solo telefono. Controllo: \(agent.pinCheck)")
                    Button("Annulla", action: end)
                } else {
                    Button("Associa un dispositivo…") { link.v = agent.startPairing() }
                }
                }
            }
        }
        .formStyle(.grouped)
        .onDisappear(perform: end)
    }
    private func end() { agent.cancelPairing(); link.v = nil }
    private static func qr(_ text: String) -> NSImage? {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(text.utf8)
        guard let out = filter.outputImage else { return nil }
        let rep = NSCIImageRep(ciImage: out)
        let image = NSImage(size: rep.size)
        image.addRepresentation(rep)
        return image
    }
}

private struct DataView: View {
    @ObservedObject var agent: Agent
    var body: some View {
        Form {
            Section("Meteo") { WeatherPlace() }
            Section("AI") {
            Toggle("Quote Claude", isOn: Binding(get: { agent.flag("claudeQuota") }, set: { agent.set("claudeQuota", $0) }))
            Text("Legge l'accesso di Claude Code dal Portachiavi e lo usa solo con api.anthropic.com.").font(.caption).foregroundStyle(.secondary)
            Toggle("Approvazioni di Claude Code dal telefono", isOn: Binding(get: { agent.flag("approvals") }, set: { agent.setApprovals($0) }))
            Text("Aggiunge gli hook a ~/.claude/settings.json (copia in settings.json.phonebox.bak). Comandi e percorsi vengono mostrati sul telefono.").font(.caption).foregroundStyle(.secondary)
            Toggle("Conversazione di Claude Code sul telefono", isOn: Binding(get: { agent.flag("shareConversation") }, set: { agent.set("shareConversation", $0) }))
            Text("Nei dettagli di una sessione: gli ultimi messaggi e i passi (nome del file, programma o sito, mai i comandi interi).").font(.caption).foregroundStyle(.secondary)
            }
            Section("Calendario e musica") {
            Toggle("Calendario", isOn: Binding(get: { agent.flag("calendar") }, set: { agent.setCalendar($0) }))
            Text("Mostra sul telefono gli eventi delle prossime due settimane.").font(.caption).foregroundStyle(.secondary)
            Toggle("Cerca le copertine mancanti su iTunes", isOn: Binding(get: { agent.flag("artSearch") }, set: { agent.set("artSearch", $0) }))
            Text("Se Music non ha la copertina, invia titolo e artista del brano a itunes.apple.com.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Schermo") {
            Toggle("Spegni il telefono insieme allo schermo del Mac", isOn: Binding(get: { agent.flag("followScreen") }, set: { agent.set("followScreen", $0) }))
            Text("Con il blocco, lo stop o il salvaschermo il pannello diventa nero e il telefono si spegne dopo il suo timeout; si riaccende quando sblocchi il Mac. Solo se PhoneBox è l'app in primo piano.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Foto") {
            LabeledContent("Cartella del widget Foto") {
                Button(Photos.folder.isEmpty ? "Scegli…" : (Photos.folder as NSString).lastPathComponent) {
                    let panel = NSOpenPanel()
                    panel.canChooseDirectories = true
                    panel.canChooseFiles = false
                    if panel.runModal() == .OK, let url = panel.url { agent.objectWillChange.send(); UserDefaults.standard.set(url.path, forKey: "photosFolder") }
                }
            }
            Text("Il telefono riceve le foto una alla volta, ridotte a 1600 px, mai i nomi dei file. Comprese le sottocartelle, fino a 5000.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Notizie") {
            TextField("Feed RSS o Atom, un indirizzo per riga", text: Binding(get: { UserDefaults.standard.string(forKey: "feeds") ?? "" }, set: {
                agent.objectWillChange.send(); UserDefaults.standard.set($0, forKey: "feeds"); agent.server.feeds.reset()
            }), axis: .vertical).lineLimit(3...8)
            Text("Letti ogni 15 minuti, solo con un widget Notizie su una pagina.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Server") {
            TextField("Host SSH, uno per riga (anche nomi di ~/.ssh/config)", text: Binding(get: { UserDefaults.standard.string(forKey: "servers") ?? "" }, set: {
                agent.objectWillChange.send(); UserDefaults.standard.set($0, forKey: "servers")
            }), axis: .vertical).lineLimit(2...8)
            Text("Solo server Linux, con una chiave senza password o ssh-agent: ssh non chiede mai nulla. Letti ogni 3 s solo mentre un widget Server è a schermo.").font(.caption).foregroundStyle(.secondary)
            }
            Section("Control Deck") {
            Toggle("Stop, riavvio e spegnimento dal pannello", isOn: Binding(get: { agent.flag("allowPower") }, set: { agent.set("allowPower", $0) }))
            Text("Il widget Controlli di alimentazione li esegue solo tenendo premuto il pulsante per 2 secondi. Riavvio e spegnimento chiedono una volta il permesso di controllare Eventi di Sistema.").font(.caption).foregroundStyle(.secondary)
            }
            if let e = agent.aiError { Text(e).foregroundStyle(.red) }
        }
        .formStyle(.grouped)
    }
}

/// Where the weather widgets are: a city looked up with Open-Meteo's geocoding (only the typed name goes there), saved
/// as "weather" in config.json, from which the panel asks Open-Meteo for the forecast.
private final class WeatherSearch: ObservableObject {
    struct Place: Hashable { let name: String, detail: String, lat: Double, lon: Double }
    @Published var query = ""
    @Published var found: [Place] = []
    @Published var note = ""
    @Published var current = (Config.json()?["weather"] as? [String: Any])?["city"] as? String ?? ""

    func search() {
        var url = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        url.queryItems = [.init(name: "name", value: query.trimmingCharacters(in: .whitespaces)), .init(name: "count", value: "6"), .init(name: "language", value: "it")]
        note = "Cerco…"
        URLSession.shared.dataTask(with: url.url!) { data, _, _ in
            let results = ((data.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any])?["results"] as? [[String: Any]] ?? []).compactMap { r -> Place? in
                guard let name = r["name"] as? String, let lat = r["latitude"] as? Double, let lon = r["longitude"] as? Double else { return nil }
                return Place(name: name, detail: [r["admin1"] as? String, r["country"] as? String].compactMap { $0 }.joined(separator: ", "), lat: lat, lon: lon)
            }
            DispatchQueue.main.async { self.found = results; self.note = data == nil ? "Open-Meteo non risponde" : results.isEmpty ? "Nessuna città trovata" : "" }
        }.resume()
    }

    func choose(_ place: Place) {
        do {
            try Config.update { c in
                var w = c["weather"] as? [String: Any] ?? [:]
                w["city"] = place.name; w["lat"] = place.lat; w["lon"] = place.lon
                c["weather"] = w
            }
            current = place.name; found = []; query = ""; note = "Salvata: il pannello la usa al prossimo aggiornamento."
        } catch { note = "\(error)" }
    }
}

private struct WeatherPlace: View {
    @StateObject private var m = WeatherSearch()
    var body: some View {
        LabeledContent("Città attuale", value: m.current.isEmpty ? "—" : m.current)
        HStack {
            TextField("Cerca una città", text: $m.query).onSubmit(m.search)
            Button("Cerca", action: m.search).disabled(m.query.trimmingCharacters(in: .whitespaces).count < 2)
        }
        ForEach(m.found, id: \.self) { place in
            Button { m.choose(place) } label: { VStack(alignment: .leading) { Text(place.name); Text(place.detail).font(.caption).foregroundStyle(.secondary) } }
                .buttonStyle(.plain)
        }
        if !m.note.isEmpty { Text(m.note).font(.caption).foregroundStyle(.secondary) }
    }
}
