import AppKit
import ServiceManagement
import SwiftUI
import TafelKit
import WebKit

/// Menüleisten-Programm: verbindet Quelle (Claude Code), Leitung (SessCue Connector) und das Probefenster am Mac.
final class Programm: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    private let quelle = Quelle(), leitung = Leitung(), klingel = Klingel(), lage = Lage()
    private var regel = Klingelregel(start: Date().timeIntervalSince1970)
    private var ordner: [String: String] = [:]
    private var einstellungen: NSWindow?
    private var einstellungenZu = Date.distantPast
    private var symbol: NSStatusItem!
    private var fenster: NSWindow?
    private var seite: WKWebView?
    private var zustand: Zustand?
    /// Die Seite richtet ihre Texte nach `lang`; so stimmt die Sprache auch auf dem iPad.
    private let html = (Bundle.main.url(forResource: "tafel", withExtension: "html").flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "")
        .replacingOccurrences(of: "<html lang=\"de\">", with: t("<html lang=\"de\">", "<html lang=\"en\">"))

    func applicationDidFinishLaunching(_: Notification) {
        UserDefaults.standard.register(defaults: Werte.vorgaben)
        symbol = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        symbol.button?.image = NSImage(systemSymbolName: "rectangle.stack.badge.person.crop", accessibilityDescription: "SessCue")
        let m = NSMenu(); m.delegate = self; symbol.menu = m

        quelle.neu = { z, o in DispatchQueue.main.async { [self] in zustand = z; ordner = o; verteile(); klingle(z) } }
        leitung.verbunden = { DispatchQueue.main.async { [self] in
            leitung.sende(["type": "page", "html": html])
            quelle.auffrischen()    // nicht den gespeicherten Zustand: Er kann vom Vorabend sein
        } }
        leitung.tipp = { [quelle] in quelle.tipp($0) }
        quelle.start(skript: Bundle.main.url(forResource: "meldung", withExtension: "sh"))
        Connector.gleicheAb()
        leitung.start()
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [self] e in
            if e.keyCode == 43, e.modifierFlags.intersection(.deviceIndependentFlagsMask) == .command { zeigeEinstellungen(); return nil }     // Cmd + Komma
            guard e.keyCode == 53, imVollbild, e.window === fenster else { return e }     // Esc
            schalteVollbild(); return nil
        }
        if CommandLine.arguments.contains("--anmeldung") { anmeldung() }
        // Beim allerersten Start zeigt sich die Tafel von selbst: Das Symbol oben übersieht man leicht
        if CommandLine.arguments.contains("--tafel") || UserDefaults.standard.object(forKey: "tafelOffen") as? Bool ?? true { oeffneTafel() }
    }

    /// Doppelklick auf die laufende App.
    func applicationShouldHandleReopen(_: NSApplication, hasVisibleWindows _: Bool) -> Bool { zeigeTafel(); return false }

    func applicationWillTerminate(_: Notification) { quelle.beende(); Connector.beende() }

    private func klingle(_ z: Zustand) {
        if let ton = z.ton, ton.werkzeug != "Codex" { lage.letzteMeldung = ton.uhr }
        let neu = regel.pruefe(z, !Werte.wert("klingeln", nil) || Self.bildschirmeAus() ? .stumm
                                  : Werte.wert("mikrofonStill", nil) && Klingel.mikrofonAn() ? .mikrofon : .frei)
        if neu.isEmpty { return }
        let toene: [String] = neu.map { Werte.wert("ton", ordner[$0.id]) }
        let laut = neu.filter { Werte.wert("ansagen", ordner[$0.id]) }
        klingel.spiele(ton: toene.first { $0 != Werte.keinTon } ?? Werte.keinTon, ansage: laut.isEmpty ? nil : ansage(laut))
    }

    private static func bildschirmeAus() -> Bool {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &n) == .success, n > 0 else { return true }
        return ids.prefix(Int(n)).allSatisfy { CGDisplayIsAsleep($0) != 0 }
    }

    private func verteile() {
        guard let zustand, let d = try? JSONEncoder().encode(zustand), let o = try? JSONSerialization.jsonObject(with: d) else { return }
        leitung.sende(["type": "state", "state": o])
        seite?.callAsyncJavaScript("window.show(z)", arguments: ["z": String(decoding: d, as: UTF8.self)], in: nil, in: .page)
    }

    // MARK: Menü

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        m.addItem(withTitle: t("Tafel am Mac zeigen", "Show Board on This Mac"), action: #selector(zeigeTafel), keyEquivalent: "").target = self
        let v = m.addItem(withTitle: t("Vollbild (Esc beendet)", "Full Screen (Esc to Exit)"), action: #selector(schalteVollbild), keyEquivalent: "")
        v.target = self; v.state = imVollbild ? .on : .off
        let k = m.addItem(withTitle: t("Klingeln", "Chime"), action: #selector(schalteKlingeln), keyEquivalent: "")
        k.target = self; k.state = Werte.wert("klingeln", nil) ? .on : .off
        m.addItem(withTitle: t("Einstellungen …", "Settings…"), action: #selector(zeigeEinstellungen), keyEquivalent: ",").target = self
        let a = m.addItem(withTitle: t("Bei der Anmeldung starten", "Open at Login"), action: #selector(anmeldung), keyEquivalent: "")
        a.target = self; a.state = SMAppService.mainApp.status == .enabled ? .on : .off
        m.addItem(.separator())
        m.addItem(withTitle: t("Beenden", "Quit"), action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    @objc private func anmeldung() {
        let s = SMAppService.mainApp
        do { if s.status == .enabled { try s.unregister() } else { try s.register() } } catch { NSAlert(error: error).runModal() }
    }

    @objc private func schalteKlingeln() { UserDefaults.standard.set(!Werte.wert("klingeln", nil), forKey: "klingeln") }

    // MARK: Einstellungen

    @objc private func zeigeEinstellungen() {
        if einstellungen == nil {
            let f = NSWindow(contentViewController: NSHostingController(rootView: EinstellungenAnsicht(
                lage: lage, probe: { [klingel] ton in klingel.spiele(ton: ton, ansage: nil) }, hallo: { [klingel] in klingel.beispiel() }, stimmprobe: { [klingel] in
                    klingel.spiele(ton: Werte.keinTon, ansage: t("Hallo, so klinge ich.", "Hello, this is how I sound.")); klingel.bereiteBeispielVor()
                }, zeigenGeaendert: { [quelle] in quelle.zeigenGeaendert() }, codexGeaendert: { [quelle] in quelle.codexGeaendert() },
                connectorGeaendert: { [leitung] in Connector.gleicheAb(); if !Connector.an { leitung.trenne() } })))
            f.title = t("Einstellungen", "Settings"); f.styleMask = [.titled, .closable]; f.isReleasedWhenClosed = false
            f.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]      // auch über der Tafel im Vollbild
            einstellungen = f
            // Ein Klick daneben schließt es, wie bei einem Menü.
            NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: f, queue: .main) { [weak self] _ in self?.einstellungenZu = Date(); f.close() }
        }
        guard let f = einstellungen else { return }
        if !f.isVisible {
            klingel.bereiteBeispielVor()
            lage.stimmen = Werte.stimmen        // auch inzwischen geladene
            lage.connector = Connector.stand
            f.contentView?.layoutSubtreeIfNeeded()
        }
        if !f.isVisible, let s = (fenster?.isVisible == true ? fenster?.screen : nil) ?? NSScreen.main {
            f.contentView.map { f.setContentSize($0.fittingSize) }      // vorher ist es noch zu klein, die Mitte läge falsch
            f.setFrameOrigin(NSPoint(x: s.frame.midX - f.frame.width / 2, y: s.frame.midY - f.frame.height / 2))
        }
        NSApp.activate(); f.makeKeyAndOrderFront(nil)
    }

    /// Rechtsklick auf eine Karte: gilt für ihr Projekt.
    private func zeigeMenue(_ id: String) {
        guard let o = ordner[id] else { return }
        let name = projektName(o), m = NSMenu()
        func punkt(_ in_: NSMenu, _ titel: String, an: Bool = false, bild: NSImage? = nil, _ tun: @escaping () -> Void) {
            let p = Punkt(titel, tun); p.state = an ? .on : .off; p.image = bild; in_.addItem(p)
        }
        func auswahl(_ titel: String, _ schluessel: String, _ werte: [(String, NSImage?)]) {
            let u = NSMenu(), eigener = Werte.eigener(schluessel, o) as? String
            punkt(u, t("Wie eingestellt", "Use Default"), an: eigener == nil) { Werte.setze(schluessel, o, nil) }
            u.addItem(.separator())
            for (w, b) in werte { punkt(u, Werte.anzeige(w), an: eigener == w, bild: b) { [klingel] in
                Werte.setze(schluessel, o, w)
                if schluessel == "ton" { klingel.spiele(ton: w, ansage: nil) }
            } }
            let p = NSMenuItem(title: t("\(titel) für „\(name)“", "\(titel) for “\(name)”"), action: nil, keyEquivalent: ""); p.submenu = u; m.addItem(p)
        }
        punkt(m, t("Fenster nach vorn holen", "Bring Window to Front")) { [quelle] in quelle.tipp(id) }
        m.addItem(.separator())
        auswahl(t("Ton", "Sound"), "ton", (Werte.toene + [Werte.keinTon]).map { ($0, nil) })
        auswahl(t("Rahmenfarbe", "Highlight Color"), "farbe", Werte.farben.map { ($0.0, EinstellungenAnsicht.punkt($0.1)) })
        for (titel, s) in [(t("Ansagen", "Announce"), "ansagen"), (t("Zeigen, worum es geht", "Show What It’s About"), "zeigen")] {
            let an: Bool = Werte.wert(s, o)
            punkt(m, titel, an: an) { [quelle] in Werte.setze(s, o, !an); quelle.zeigenGeaendert() }
        }
        m.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    // MARK: Probefenster

    private var imVollbild: Bool { fenster?.styleMask.contains(.fullScreen) == true }

    @objc private func zeigeTafel() { oeffneTafel(); NSApp.activate(); fenster?.makeKeyAndOrderFront(nil) }

    @objc private func schalteVollbild() { zeigeTafel(); fenster?.toggleFullScreen(nil) }

    private func oeffneTafel() {
        if fenster == nil {
            let k = WKWebViewConfiguration(); k.userContentController.add(self, name: "connector")
            k.userContentController.addUserScript(WKUserScript(source: "window.mac=true", injectionTime: .atDocumentStart, forMainFrameOnly: true))
            let w = WKWebView(frame: NSRect(x: 0, y: 0, width: 1024, height: 768), configuration: k)
            w.navigationDelegate = self; w.loadHTMLString(html, baseURL: nil); seite = w
            let f = NSWindow(contentRect: w.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
            f.title = "SessCue"; f.isReleasedWhenClosed = false; f.contentView = w; f.center(); f.setFrameAutosaveName("Tafel")
            f.contentMinSize = NSSize(width: 420, height: 300); f.delegate = self
            f.collectionBehavior = .fullScreenPrimary       // Programme ohne Dock-Symbol bekommen den grünen Knopf sonst nicht
            fenster = f; passeAn()
            f.orderFrontRegardless()
            if UserDefaults.standard.bool(forKey: "vollbild") { f.toggleFullScreen(nil) }
        }
        UserDefaults.standard.set(true, forKey: "tafelOffen")
        fenster?.orderFrontRegardless()
    }

    // Offen und Vollbild überstehen einen Neustart.
    func windowDidEnterFullScreen(_: Notification) { UserDefaults.standard.set(true, forKey: "vollbild") }
    func windowDidExitFullScreen(_: Notification) { UserDefaults.standard.set(false, forKey: "vollbild") }
    func windowWillClose(_: Notification) { UserDefaults.standard.set(false, forKey: "tafelOffen") }

    func windowDidResize(_: Notification) { passeAn() }

    /// Die Anzeige wächst und schrumpft mit dem Fenster. Unter 75 % würde die Schrift zu klein: Dann werden zuerst die
    /// Karten flacher (macht die Seite selbst), und nur ein sehr schmales Fenster verkleinert weiter.
    private func passeAn() {
        guard let g = seite?.bounds.size else { return }
        seite?.pageZoom = max(min(g.width / 1024, g.height / 768), min(0.75, g.width / 800))
    }

    func webView(_: WKWebView, didFinish _: WKNavigation!) { verteile() }

    func userContentController(_: WKUserContentController, didReceive n: WKScriptMessage) {
        guard let k = n.body as? [String: Any], let art = k["art"] as? String else { return }
        if Date().timeIntervalSince(einstellungenZu) < 0.5 { return }       // dieser Klick hat nur die Einstellungen geschlossen
        let id = k["id"] as? String ?? ""
        switch art {
        case "tipp": quelle.tipp(id)
        case "menue": zeigeMenue(id)
        case "einstellungen": zeigeEinstellungen()
        default: break
        }
    }
}

/// Menüpunkt, der eine Handlung ausführt.
final class Punkt: NSMenuItem {
    private let tun: () -> Void
    init(_ titel: String, _ tun: @escaping () -> Void) { self.tun = tun; super.init(title: titel, action: #selector(los), keyEquivalent: ""); target = self }
    required init(coder: NSCoder) { fatalError() }
    @objc private func los() { tun() }
}

let programm = Programm()
NSApplication.shared.delegate = programm
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
