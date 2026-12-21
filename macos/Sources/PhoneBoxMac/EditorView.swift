import SwiftUI

/// The pages being edited. Every change is saved to config.json half a second later and the phone follows.
final class EditorModel: ObservableObject {
    @Published var pages: [[String: Any]] = []
    @Published var pageId: String? { didSet { if pageId != oldValue { widgetId = nil; drag = nil } } }
    @Published var widgetId: String?
    @Published private(set) var screen = Screen.phone
    @Published var drag: (id: String, cell: Layout.Cell)?
    @Published var error: String?
    /// The page being renamed in the Rename sheet, with the title and icon typed so far.
    @Published var renaming: String?
    @Published var renameTitle = ""
    @Published var renameIcon = ""
    @Published private var undoStack: [[[String: Any]]] = []
    private var dirty = false, pending: DispatchWorkItem?

    static func id(_ o: [String: Any]) -> String { o["id"] as? String ?? "" }
    var pageIndex: Int? { pages.firstIndex { Self.id($0) == pageId } }
    var page: [String: Any]? { pageIndex.map { pages[$0] } }
    var widgets: [[String: Any]] { page?["widgets"] as? [[String: Any]] ?? [] }
    var widget: [String: Any]? { widgets.first { Self.id($0) == widgetId } }
    var canUndo: Bool { !undoStack.isEmpty }

    func load() {
        if dirty { return }
        guard let config = Config.json() else { error = "config.json non è JSON valido"; return }
        pages = Config.pages(config, screen)
        if pageIndex == nil { pageId = pages.first.map(Self.id) }
    }
    /// Starts from the file unless a change is still waiting, so the phone's notes and the Settings window are not undone.
    func edit(_ change: (inout [[String: Any]]) -> Void) {
        if !dirty {
            guard let config = Config.json() else { error = "config.json non è JSON valido"; return }
            pages = Config.pages(config, screen)
            undoStack = Array((undoStack + [pages]).suffix(50))
        }
        change(&pages)
        dirty = true
        error = nil
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.flush() }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: item)
    }
    func flush() {
        guard dirty else { return }
        pending?.cancel()
        do { try Config.update { $0[screen.key] = pages }; dirty = false } catch { self.error = "Non salvato: \(error)" }
    }
    /// The iPad's pages start as a copy of the phone's, the first time they are opened.
    func show(_ next: Screen) {
        flush()
        guard !dirty, next != screen else { return }
        do {
            if let config = Config.json(), config[next.key] == nil { try Config.update { $0[next.key] = Config.pages($0) } }
        } catch { self.error = "Non salvato: \(error)"; return }
        screen = next
        (undoStack, widgetId, drag, error) = ([], nil, nil, nil)
        load()
    }
    func undo() {
        flush()
        guard !dirty, let last = undoStack.popLast() else { return }
        pages = last
        if pageIndex == nil { pageId = pages.first.map(Self.id) }
        dirty = true
        flush()
    }

    func editPage(_ change: (inout [String: Any]) -> Void) {
        let target = pageId
        edit { all in if let i = all.firstIndex(where: { Self.id($0) == target }) { change(&all[i]) } }
    }
    func editWidget(_ id: String, _ change: (inout [String: Any]) -> Void) {
        editPage { page in
            var list = page["widgets"] as? [[String: Any]] ?? []
            if let i = list.firstIndex(where: { Self.id($0) == id }) { change(&list[i]) }
            page["widgets"] = list
        }
    }
    func option(_ key: String) -> Any? { (widget?["options"] as? [String: Any])?[key] }
    func setOption(_ key: String, _ value: Any) {
        guard let id = widgetId else { return }
        editWidget(id) { w in
            var o = w["options"] as? [String: Any] ?? [:]
            o[key] = value
            w["options"] = o
        }
    }
    func others(_ id: String?) -> [Layout.Cell] { widgets.filter { Self.id($0) != id }.map(Layout.cell) }
    func fits(_ id: String, _ c: Layout.Cell) -> Bool {
        let m = Catalog.minimum(widgets.first { Self.id($0) == id }?["type"] as? String ?? "")
        return c.w >= m.w && c.h >= m.h && Layout.fits(c, among: others(id), rows: screen.rows)
    }
    func move(_ id: String, to c: Layout.Cell) {
        guard fits(id, c) else { error = "Lo spazio è occupato o troppo piccolo per questo widget."; return }
        editWidget(id) { ($0["x"], $0["y"], $0["w"], $0["h"]) = (c.x, c.y, c.w, c.h) }
    }
    func addWidget(_ type: String) {
        guard page != nil, let e = Catalog.entry(type) else { return }
        guard let c = Layout.place(e["w"] as? Int ?? 3, e["h"] as? Int ?? 2, min: Catalog.minimum(type), among: others(nil), rows: screen.rows) else {
            error = "Non c'è spazio: riduci o togli un widget."
            return
        }
        let id = Layout.freeId(widgets.map(Self.id), "w")
        editPage { page in
            page["widgets"] = (page["widgets"] as? [[String: Any]] ?? []) +
                [["id": id, "type": type, "x": c.x, "y": c.y, "w": c.w, "h": c.h, "options": Catalog.defaults(type)] as [String: Any]]
        }
        widgetId = id
    }
    func removeWidget() {
        guard let id = widgetId else { return }
        editPage { $0["widgets"] = ($0["widgets"] as? [[String: Any]] ?? []).filter { Self.id($0) != id } }
        widgetId = nil
    }
    func addPage(_ page: [String: Any]) {
        edit { $0.append(page) }
        pageId = Self.id(page)
    }
    func newPage() {
        addPage(["id": "p-" + UUID().uuidString.prefix(8).lowercased(), "title": "Nuova pagina", "icon": "⭐️", "enabled": true, "widgets": [Any]()])
    }
    func startRename(_ id: String) {
        guard let p = pages.first(where: { Self.id($0) == id }) else { return }
        renameTitle = p["title"] as? String ?? ""; renameIcon = p["icon"] as? String ?? ""; renaming = id
    }
    func finishRename() {
        guard let id = renaming else { return }
        let title = renameTitle.trimmingCharacters(in: .whitespacesAndNewlines), icon = renameIcon.trimmingCharacters(in: .whitespacesAndNewlines)
        renaming = nil
        guard !title.isEmpty else { return }
        edit { all in if let i = all.firstIndex(where: { Self.id($0) == id }) { all[i]["title"] = title; all[i]["icon"] = icon } }
    }
    func duplicatePage() {
        guard var copy = page else { return }
        copy["id"] = "p-" + UUID().uuidString.prefix(8).lowercased()
        copy["title"] = "\(copy["title"] as? String ?? "") (copia)"
        addPage(copy)
    }
    func removePage() {
        let target = pageId
        edit { all in all.removeAll { Self.id($0) == target } }
        pageId = pages.first.map(Self.id)
    }
}

struct EditorView: View {
    let server: Server
    @AppStorage("editorPreview") private var preview = true
    @StateObject private var model = EditorModel()

    var body: some View {
        NavigationSplitView {
            PageList(model: model).navigationSplitViewColumnWidth(min: 190, ideal: 220, max: 300)
        } detail: {
            VStack(spacing: 12) {
                Canvas12(model: model, server: preview ? server : nil).frame(maxWidth: .infinity, maxHeight: .infinity)
                if let e = model.error { Label(e, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.red) }
                Text("Trascina per spostare, l'angolo in basso a destra per ridimensionare. Le modifiche si salvano da sole.").font(.caption).foregroundStyle(.secondary)
            }
            .padding(20)
            .frame(minWidth: 480)
            .inspector(isPresented: .constant(true)) { Inspector(model: model).inspectorColumnWidth(min: 240, ideal: 280, max: 360) }
            .navigationTitle(model.page?["title"] as? String ?? "Gestore pagine")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Schermo", selection: Binding(get: { model.screen }, set: { model.show($0) })) {
                        ForEach(Screen.allCases, id: \.self) { Text($0.name).tag($0) }
                    }.pickerStyle(.segmented)
                }
                ToolbarItemGroup(placement: .primaryAction) {
                    Toggle("Anteprima", systemImage: "eye", isOn: $preview).help("Mostra il pannello vero con i dati di questo Mac")
                    Button("Annulla modifica", systemImage: "arrow.uturn.backward") { model.undo() }.disabled(!model.canUndo)
                    Button("Elimina widget", systemImage: "trash") { model.removeWidget() }.disabled(model.widget == nil)
                    Menu("Aggiungi widget", systemImage: "plus") {
                        ForEach(Catalog.categories, id: \.self) { category in
                            Menu(category) {
                                ForEach(Catalog.all.filter { $0["category"] as? String == category }.compactMap { $0["type"] as? String }, id: \.self) { type in
                                    Button(label(type)) { model.addWidget(type) }
                                }
                            }
                        }
                    }.disabled(model.page == nil)
                }
            }
        }
        .frame(minWidth: 980, minHeight: 540)
        .onAppear { model.load() }
        .onDisappear { model.flush() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didBecomeKeyNotification)) { _ in model.load() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.willTerminateNotification)) { _ in model.flush() }
    }
}

private func label(_ type: String) -> String {
    let e = Catalog.entry(type)
    return "\(e?["icon"] as? String ?? "◻️") \(e?["name"] as? String ?? type)"
}

private struct PageList: View {
    @ObservedObject var model: EditorModel
    var body: some View {
        VStack(alignment: .leading) {
            List(selection: $model.pageId) {
                ForEach(model.pages.map(EditorModel.id), id: \.self) { id in
                    let p = model.pages.first { EditorModel.id($0) == id } ?? [:]
                    Text("\(p["icon"] as? String ?? "") \(p["title"] as? String ?? "")").opacity(p["enabled"] as? Bool == false ? 0.4 : 1)
                        .contextMenu { Button("Rinomina…") { model.startRename(id) } }
                }
                .onMove { from, to in model.edit { $0.move(fromOffsets: from, toOffset: to) } }
            }
            HStack {
                Menu("Pagina") {
                    Button("Nuova vuota") { model.newPage() }
                    Menu("Da modello") {
                        ForEach(Templates.all.compactMap { $0["id"] as? String }, id: \.self) { id in
                            Button(Templates.all.first { $0["id"] as? String == id }?["title"] as? String ?? id) { if let p = Templates.page(id) { model.addPage(p) } }
                        }
                    }
                    Button("Rinomina…") { if let id = model.pageId { model.startRename(id) } }.disabled(model.page == nil)
                    Button("Duplica") { model.duplicatePage() }.disabled(model.page == nil)
                    Divider()
                    Button("Elimina", role: .destructive) { model.removePage() }.disabled(model.pages.count < 2 || model.page == nil)
                }.fixedSize()
                Spacer()
                Button("Sposta su", systemImage: "chevron.up") { shift(-1) }.labelStyle(.iconOnly).disabled(model.pageIndex ?? 0 == 0)
                Button("Sposta giù", systemImage: "chevron.down") { shift(1) }.labelStyle(.iconOnly).disabled((model.pageIndex ?? 0) >= model.pages.count - 1)
            }.padding([.horizontal, .bottom], 8)
        }
        .alert("Rinomina pagina", isPresented: Binding(get: { model.renaming != nil }, set: { if !$0 { model.renaming = nil } })) {
            TextField("Titolo", text: $model.renameTitle)
            TextField("Icona (emoji)", text: $model.renameIcon)
            Button("Rinomina") { model.finishRename() }
            Button("Annulla", role: .cancel) { model.renaming = nil }
        }
    }
    private func shift(_ by: Int) {
        guard let id = model.pageId else { return }
        model.edit { $0 = Config.moved($0, id, by) }
    }
}

private struct Canvas12: View {
    @ObservedObject var model: EditorModel
    /// For the live preview; nil when it is off.
    let server: Server?
    var body: some View {
        GeometryReader { geo in
            let cw = geo.size.width / CGFloat(Layout.cols), ch = geo.size.height / CGFloat(model.screen.rows)
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 18, style: .continuous).fill(.black).onTapGesture { model.widgetId = nil }
                if let server { PanelPreview(server: server, pages: model.pages, pageId: model.pageId, screen: model.screen).allowsHitTesting(false).accessibilityHidden(true) }
                Path { p in
                    for i in 1..<Layout.cols { p.move(to: .init(x: CGFloat(i) * cw, y: 0)); p.addLine(to: .init(x: CGFloat(i) * cw, y: geo.size.height)) }
                    for i in 1..<model.screen.rows { p.move(to: .init(x: 0, y: CGFloat(i) * ch)); p.addLine(to: .init(x: geo.size.width, y: CGFloat(i) * ch)) }
                }.stroke(.white.opacity(0.08)).allowsHitTesting(false)
                ForEach(model.widgets.map(EditorModel.id), id: \.self) { id in
                    if let w = model.widgets.first(where: { EditorModel.id($0) == id }) { tile(w, id, cw, ch) }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .coordinateSpace(name: "grid")
        }
        .aspectRatio(model.screen.aspect, contentMode: .fit)
    }

    private func tile(_ w: [String: Any], _ id: String, _ cw: CGFloat, _ ch: CGFloat) -> some View {
        let saved = Layout.cell(w), dragging = model.drag?.id == id
        let c = dragging ? model.drag!.cell : saved
        let ok = !dragging || model.fits(id, c), selected = model.widgetId == id
        let plain = server == nil || dragging // the preview draws the widget itself
        func gesture(_ target: @escaping (Int, Int) -> Layout.Cell) -> some Gesture {
            DragGesture(minimumDistance: 3, coordinateSpace: .named("grid"))
                .onChanged { g in
                    model.widgetId = id
                    model.drag = (id, target(Int((g.translation.width / cw).rounded()), Int((g.translation.height / ch).rounded())))
                }
                .onEnded { _ in
                    if let d = model.drag, d.id == id, d.cell != saved { model.move(id, to: d.cell) }
                    model.drag = nil
                }
        }
        return RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(LinearGradient(colors: [.white.opacity(selected ? 0.3 : 0.18), .white.opacity(0.05), .white.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing).opacity(plain ? 1 : 0.001))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(ok ? (selected ? Color.accentColor : .white.opacity(0.2)) : .red, lineWidth: selected ? 2 : 1))
            .overlay(Text(plain ? label(w["type"] as? String ?? "") : "").font(.callout).foregroundStyle(.white).multilineTextAlignment(.center).padding(4))
            .overlay(alignment: .bottomTrailing) {
                Image(systemName: "arrow.down.right").font(.caption2).foregroundStyle(.white.opacity(0.7)).frame(width: 22, height: 22).contentShape(Rectangle())
                    .highPriorityGesture(gesture { dx, dy in
                        Layout.Cell(x: saved.x, y: saved.y, w: max(1, min(Layout.cols - saved.x, saved.w + dx)), h: max(1, min(model.screen.rows - saved.y, saved.h + dy)))
                    })
            }
            .frame(width: max(8, CGFloat(c.w) * cw - 6), height: max(8, CGFloat(c.h) * ch - 6))
            .contentShape(Rectangle())
            .onTapGesture { model.widgetId = id }
            .gesture(gesture { dx, dy in
                Layout.Cell(x: max(0, min(Layout.cols - saved.w, saved.x + dx)), y: max(0, min(model.screen.rows - saved.h, saved.y + dy)), w: saved.w, h: saved.h)
            })
            .offset(x: CGFloat(c.x) * cw + 3, y: CGFloat(c.y) * ch + 3)
            .zIndex(dragging ? 1 : 0)
            .accessibilityLabel(label(w["type"] as? String ?? ""))
    }
}

private struct Inspector: View {
    @ObservedObject var model: EditorModel
    var body: some View {
        Form {
            if let w = model.widget, let id = model.widgetId {
                let type = w["type"] as? String ?? ""
                Section(label(type)) {
                    Text(Catalog.entry(type)?["desc"] as? String ?? "").font(.caption).foregroundStyle(.secondary)
                    step("Colonna", id, w, \.x, 1)
                    step("Riga", id, w, \.y, 1)
                    step("Larghezza", id, w, \.w, 0)
                    step("Altezza", id, w, \.h, 0)
                }
                let options = (Catalog.entry(type)?["options"] as? [[String: Any]] ?? []).filter { $0["key"] is String }
                if !options.isEmpty {
                    Section("Opzioni") { ForEach(options.indices, id: \.self) { i in OptionRow(model: model, o: options[i]) } }.id("\(model.pageId ?? "")/\(id)")
                }
            } else if let p = model.page {
                Section("Pagina") {
                    TextField("Titolo", text: pageText("title", p))
                    TextField("Icona", text: pageText("icon", p))
                    Toggle("Visibile", isOn: Binding(get: { p["enabled"] as? Bool != false }, set: { on in model.editPage { $0["enabled"] = on } }))
                }
                Text("Scegli un widget per modificarlo.").font(.caption).foregroundStyle(.secondary)
            }
        }.formStyle(.grouped)
    }
    private func pageText(_ key: String, _ p: [String: Any]) -> Binding<String> {
        Binding(get: { p[key] as? String ?? "" }, set: { v in if v != p[key] as? String { model.editPage { $0[key] = v } } })
    }
    private func step(_ name: String, _ id: String, _ w: [String: Any], _ key: WritableKeyPath<Layout.Cell, Int>, _ base: Int) -> some View {
        let c = Layout.cell(w)
        func go(_ by: Int) { var n = c; n[keyPath: key] += by; model.move(id, to: n) }
        return Stepper("\(name): \(c[keyPath: key] + base)", onIncrement: { go(1) }, onDecrement: { go(-1) })
    }
}

private struct OptionRow: View {
    @ObservedObject var model: EditorModel
    let o: [String: Any]
    private var key: String { o["key"] as? String ?? "" }
    private var name: String { o["label"] as? String ?? key }
    private var value: Any? { model.option(key) ?? o["default"] }
    private var choices: [(id: String, name: String)] { (o["choices"] as? [[Any]] ?? []).filter { $0.count > 1 }.map { ("\($0[0])", "\($0[1])") } }

    var body: some View {
        switch o["type"] as? String {
        case "bool": Toggle(name, isOn: Binding(get: { value as? Bool ?? false }, set: { model.setOption(key, $0) }))
        case "select": picker(choices)
        case "shortcut": picker([("", "Nessuna")] + shortcuts)
        case "multi": many(choices)
        case "shortcuts": many(shortcuts)
        case "pages": many(model.pages.map { (EditorModel.id($0), $0["title"] as? String ?? "") })
        case "number":
            TextField(name, value: Binding(get: { (value as? NSNumber)?.doubleValue ?? 0 }, set: { v in
                let n = min((o["max"] as? NSNumber)?.doubleValue ?? 1e9, max((o["min"] as? NSNumber)?.doubleValue ?? -1e9, v))
                if n != (value as? NSNumber)?.doubleValue { model.setOption(key, n == n.rounded() ? Int(n) as Any : n) }
            }), format: .number)
        case "lines", "stack-widgets": LinesField(name: name, start: value as? [String] ?? []) { model.setOption(key, $0) } // a stack: one widget type per line
        case "textarea": TextField(name, text: text, axis: .vertical).lineLimit(3...8)
        case "text", "color": TextField(name, text: text)
        default: EmptyView()
        }
    }
    private var shortcuts: [(id: String, name: String)] { Config.shortcuts().map { (EditorModel.id($0), $0["label"] as? String ?? "") } }
    private var text: Binding<String> {
        Binding(get: { value.map { "\($0)" } ?? "" }, set: { v in if v != value.map({ "\($0)" }) { model.setOption(key, v) } })
    }
    private func picker(_ list: [(id: String, name: String)]) -> some View {
        Picker(name, selection: Binding(get: { value.map { "\($0)" } ?? "" }, set: { model.setOption(key, $0) })) {
            ForEach(list, id: \.id) { Text($0.name).tag($0.id) }
        }
    }
    private func many(_ list: [(id: String, name: String)]) -> some View {
        let on = value as? [String] ?? []
        return DisclosureGroup(name) {
            ForEach(list, id: \.id) { item in
                Toggle(item.name, isOn: Binding(get: { on.contains(item.id) }, set: { model.setOption(key, $0 ? on + [item.id] : on.filter { $0 != item.id }) }))
            }
        }
    }
}

/// One entry per line; its own text, so an empty last line survives while typing.
private struct LinesField: View {
    let name: String, set: ([String]) -> Void
    @StateObject private var text: LinesText
    init(name: String, start: [String], set: @escaping ([String]) -> Void) {
        self.name = name
        self.set = set
        _text = StateObject(wrappedValue: LinesText(start.joined(separator: "\n")))
    }
    var body: some View {
        VStack(alignment: .leading) {
            Text("\(name) (uno per riga)")
            TextEditor(text: Binding(get: { text.v }, set: { v in
                if v == text.v { return }
                text.v = v
                set(v.split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty })
            })).frame(minHeight: 80)
        }
    }
}
private final class LinesText: ObservableObject {
    @Published var v: String
    init(_ v: String) { self.v = v }
}
