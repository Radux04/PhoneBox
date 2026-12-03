import SwiftUI
import WebKit

/// The real panel behind the editor's tiles, with the unsaved pages. It only reads: no request from it can change anything.
struct PanelPreview: NSViewRepresentable {
    let server: Server, pages: [[String: Any]], pageId: String?, screen: Screen

    func makeCoordinator() -> Coordinator { Coordinator(server) }
    func makeNSView(context: Context) -> WKWebView { context.coordinator.make() }
    func updateNSView(_ view: WKWebView, context: Context) { context.coordinator.show(pages, pageId, screen) }
    static func dismantleNSView(_ view: WKWebView, coordinator: Coordinator) { view.load(URLRequest(url: URL(string: "about:blank")!)) } // ends its polling

    /// What the panel gets. The edited page is shown even when it is hidden on the phone.
    static func message(_ config: [String: Any], _ pages: [[String: Any]], _ pageId: String?, _ screen: Screen) -> [String: Any] {
        var config = config
        let index = pages.firstIndex { EditorModel.id($0) == pageId }
        config[screen.key] = pages
        if let index { var all = pages; all[index]["enabled"] = true; config[screen.key] = all }
        return ["type": "phonebox-preview", "config": Config.forPhone(config, screen), "page": index ?? 0]
    }

    /// A bundled panel file, never one outside the folder.
    static func asset(_ path: String, in root: URL) -> URL? {
        guard path.hasPrefix("/www/") else { return nil }
        let file = root.appendingPathComponent(String(path.dropFirst(5))).standardizedFileURL
        return file.path.hasPrefix(root.standardizedFileURL.path + "/") ? file : nil
    }

    /// The clicks go to the tiles above.
    private final class Web: WKWebView {
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
        override var acceptsFirstResponder: Bool { false }
    }

    final class Coordinator: NSObject, WKURLSchemeHandler, WKNavigationDelegate {
        private let server: Server
        private var live = Set<ObjectIdentifier>(), sent = "", loaded = false
        private weak var web: WKWebView? // it keeps this object, as its scheme handler
        func make() -> WKWebView {
            let c = WKWebViewConfiguration()
            c.setURLSchemeHandler(self, forURLScheme: "phonebox")
            c.websiteDataStore = .nonPersistent()
            c.userContentController.addUserScript(WKUserScript(source: "window.__phoneboxSymbols = \(Self.symbolsJSON());", injectionTime: .atDocumentStart, forMainFrameOnly: false))
            let w = Web(frame: .zero, configuration: c)
            w.navigationDelegate = self
            w.underPageBackgroundColor = .black
            w.load(URLRequest(url: URL(string: "phonebox://localhost/")!))
            web = w
            return w
        }
        init(_ server: Server) { self.server = server }

        /// The panel previews only inside a frame. The frame has the size of the device's screen, scaled so that its
        /// page area (the viewport without .page's padding, 14 each side and Screen.padding) covers the canvas.
        private static let host = """
        <!doctype html><meta charset="utf-8"><style>html,body{margin:0;overflow:hidden;background:#000}iframe{border:0;position:absolute;transform-origin:0 0}</style><iframe></iframe><script>
        const f = document.querySelector('iframe'); let last = null, ready = false;
        function post() { if (ready && last) f.contentWindow.postMessage(last, location.origin); }
        function fit() { if (!last) return; const k = innerWidth / (last.w - 28); f.style.cssText = `width:${last.w}px;height:${last.h}px;transform:scale(${k}) translate(-14px,-${last.top}px)`; }
        function show(m) { const src = '/www/index.html?preview' + (m.strip ? '&topstrip' : ''); last = m; fit(); if (f.getAttribute('src') !== src) { ready = false; f.src = src; } post(); }
        addEventListener('resize', fit);
        addEventListener('message', (e) => { if (e.source === f.contentWindow && e.data?.type === 'phonebox-preview-ready') { ready = true; post(); } });
        </script>
        """

        /// The same symbols the iOS app gives its panel (PanelView.swift); the panel uses them for the iPad only.
        private static func symbolsJSON() -> String {
            let names = ["play": "play.fill", "pause": "pause.fill", "vol0": "speaker.fill", "vol1": "speaker.wave.1.fill",
                         "vol2": "speaker.wave.2.fill", "vol3": "speaker.wave.3.fill", "mute": "speaker.slash.fill"]
            let symbols = names.compactMapValues { name -> String? in
                let image = NSImage(systemSymbolName: name, accessibilityDescription: nil)?.withSymbolConfiguration(.init(pointSize: 96, weight: .regular))
                return image?.tiffRepresentation.flatMap { NSBitmapImageRep(data: $0)?.representation(using: .png, properties: [:]) }?.base64EncodedString()
            }
            guard symbols.count == names.count, let json = try? JSONSerialization.data(withJSONObject: symbols) else { return "null" }
            return String(decoding: json, as: UTF8.self)
        }

        func show(_ pages: [[String: Any]], _ pageId: String?, _ screen: Screen) {
            guard let config = Config.json() else { return }
            var m = PanelPreview.message(config, pages, pageId, screen)
            (m["w"], m["h"], m["top"], m["strip"]) = (screen.viewport.width, screen.viewport.height, screen.padding.top, screen == .ipad)
            guard let data = try? JSONSerialization.data(withJSONObject: m, options: .sortedKeys) else { return }
            let text = String(decoding: data, as: UTF8.self)
            guard text != sent else { return }
            sent = text
            push()
        }
        private func push() {
            guard loaded, !sent.isEmpty else { return }
            web?.callAsyncJavaScript("show(JSON.parse(m))", arguments: ["m": sent], in: nil, in: .page)
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { loaded = true; push() }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { loaded = false; webView.reload() }

        func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
            let id = ObjectIdentifier(task), url = task.request.url!
            live.insert(id)
            func answer(_ code: Int, _ data: Data, _ type: String) {
                guard live.remove(id) != nil else { return }
                task.didReceive(HTTPURLResponse(url: url, statusCode: code, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": type, "Cache-Control": "no-store"])!)
                task.didReceive(data)
                task.didFinish()
            }
            if url.path == "/" || url.path.isEmpty { return answer(200, Data(Self.host.utf8), "text/html; charset=utf-8") }
            if url.path.hasPrefix("/agent/api/") {
                let query = url.query(percentEncoded: true).map { "?" + $0 } ?? ""
                guard task.request.httpMethod == "GET", let r = Request.parse("GET \(url.path(percentEncoded: true).dropFirst(6))\(query) HTTP/1.1") else { return answer(403, Data(), "text/plain") }
                return server.preview(r) { code, data, type in DispatchQueue.main.async { answer(code, data, type) } }
            }
            guard let root = Bundle.main.resourceURL?.appendingPathComponent("www"), let file = PanelPreview.asset(url.path, in: root),
                  let data = try? Data(contentsOf: file) else { return answer(404, Data(), "text/plain") }
            answer(200, data, ["html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8", "svg": "image/svg+xml", "woff2": "font/woff2"][file.pathExtension] ?? "application/octet-stream")
        }
        func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) { live.remove(ObjectIdentifier(task)) }
    }
}
