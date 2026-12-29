import AppKit
import TafelKit

/// Holt das Fenster einer Sitzung nach vorn und lässt danach dessen Rand leuchten. Braucht keine Sonderrechte.
enum Fenster {
    static let claudeApp = "/Claude.app"
    /// Codex steckt in der ChatGPT-App.
    static var codexApp: String? { NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.openai.codex")?.path }
    /// Ersatz für Sitzungen ohne erkennbares Programm (wartende Hintergrundsitzungen): das zuletzt erkannte.
    static var zuletzt: String? {
        get { UserDefaults.standard.string(forKey: "terminalProgramm").flatMap { hatFenster($0) ? $0 : nil } }
        set { if newValue != zuletzt { UserDefaults.standard.set(newValue, forKey: "terminalProgramm") } }
    }

    /// `programm`: Pfad der App, in der die Sitzung läuft.
    static func hole(id: String, ordner: String?, programm: String?, farbe: NSColor) {
        guard let programm else { return }
        if programm.hasSuffix(claudeApp) {
            var c = URLComponents(); c.scheme = "claude"; c.host = "resume"; c.queryItems = [URLQueryItem(name: "session", value: id)]
            oeffne([c.string!])
        } else if programm == codexApp {
            oeffne(["codex://threads/\(id)"])
        } else if let ordner, FileManager.default.fileExists(atPath: programm + "/Contents/Resources/app/product.json") {
            oeffne(["-a", programm, "--", projektOrdner(ordner)])       // VS Code und Verwandte: genau dieses Fenster
        } else {
            oeffne(["-a", programm])        // ein Ordner öffnete im Terminal ein neues Fenster
        }
        Rahmen.zeige(farbe) { NSWorkspace.shared.runningApplications.first { $0.bundleURL?.path == programm } }
    }

    /// Das äußerste Programm über dem Prozess.
    static func programm(ueber start: Int) -> String? {
        var pid = pid_t(start)
        for _ in 0..<12 where pid > 1 {
            var puffer = [CChar](repeating: 0, count: 4096)
            if proc_pidpath(pid, &puffer, 4096) > 0, let app = programmAus(String(cString: puffer)) { return app }
            guard let i = auskunft(pid) else { break }
            pid = pid_t(i.pbi_ppid)
        }
        return nil
    }

    /// Läuft der Prozess in einem Terminal? Von einem Skript oder Zeitplan gestartet hat er keins.
    static func imTerminal(_ pid: Int) -> Bool { auskunft(pid_t(pid)).map { $0.e_tdev != UInt32.max } ?? false }

    private static func auskunft(_ pid: pid_t) -> proc_bsdinfo? {
        var i = proc_bsdinfo()
        return proc_pidinfo(pid, PROC_PIDTBSDINFO, 0, &i, Int32(MemoryLayout<proc_bsdinfo>.size)) > 0 ? i : nil
    }

    private static func oeffne(_ worte: [String]) {
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/open"); p.arguments = worte
        try? p.run()
    }
}

/// Leuchtender Rand um das geholte Fenster, so lange wie eingestellt.
enum Rahmen {
    private static var fenster: NSWindow?
    private static var takt: Timer?

    static func zeige(_ farbe: NSColor, _ programm: @escaping () -> NSRunningApplication?) {
        takt?.invalidate(); fenster?.orderOut(nil)
        let f = fenster ?? neu(); fenster = f
        f.contentView?.layer?.borderColor = farbe.cgColor
        let dauer: Int = Werte.wert("leuchtdauer", nil)
        let ab = Date().addingTimeInterval(0.5), fest = ab.addingTimeInterval(3), bis = ab.addingTimeInterval(Double(dauer))
        var nummer: Int?
        takt = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { t in
            let jetzt = Date()
            if jetzt < ab { return }
            guard jetzt < bis else { t.invalidate(); f.orderOut(nil); return }
            let liste = fensterListe()
            // Anfangs wechselt das vorderste Fenster noch. Danach bleibt der Rand bei seinem und verschwindet, solange es verdeckt ist.
            if jetzt < fest || nummer == nil { nummer = programm().flatMap { p in liste.first { $0.pid == p.processIdentifier } }?.fenster.nummer }
            guard let nummer, let oben = jetzt < fest ? liste.first(where: { $0.fenster.nummer == nummer })?.fenster.lage : freieLage(nummer, in: liste.map(\.fenster)),
                  let haupt = NSScreen.screens.first else { f.orderOut(nil); return }
            let lage = NSRect(x: oben.minX, y: haupt.frame.height - oben.maxY, width: oben.width, height: oben.height)     // von „oben links“ nach „unten links“
            if f.frame != lage { f.setFrame(lage, display: true) }
            f.alphaValue = min(1, bis.timeIntervalSince(jetzt) / 0.6)
            if !f.isVisible { f.orderFrontRegardless() }
        }
    }

    private static func neu() -> NSWindow {
        let f = NSWindow(contentRect: .zero, styleMask: .borderless, backing: .buffered, defer: false)
        f.isOpaque = false; f.backgroundColor = .clear; f.hasShadow = false; f.ignoresMouseEvents = true
        f.isReleasedWhenClosed = false; f.level = .statusBar; f.animationBehavior = .none
        f.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        let v = NSView(); v.wantsLayer = true
        v.layer?.borderWidth = 8; v.layer?.cornerRadius = 16
        f.contentView = v
        return f
    }

    /// Alle sichtbaren Fenster von vorn nach hinten.
    private static func fensterListe() -> [(pid: pid_t, fenster: FensterLage)] {
        (CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []).compactMap {
            guard $0[kCGWindowLayer as String] as? Int == 0, $0[kCGWindowAlpha as String] as? Double ?? 0 > 0, let pid = $0[kCGWindowOwnerPID as String] as? pid_t,
                  let n = $0[kCGWindowNumber as String] as? Int, let b = $0[kCGWindowBounds as String] as? NSDictionary, let r = CGRect(dictionaryRepresentation: b) else { return nil }
            return (pid, FensterLage(nummer: n, lage: r))
        }
    }
}
