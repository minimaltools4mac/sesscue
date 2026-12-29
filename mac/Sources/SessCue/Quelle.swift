import Foundation
import TafelKit

/// Liest die Sitzungsliste und die Ton-Meldungen. Alles auf einer Warteschlange.
final class Quelle {
    let schlange = DispatchQueue(label: "quelle")
    var neu: ((Zustand, [String: String]) -> Void)?     // dazu je Sitzung der Projektordner
    /// Für Proben umlenkbar, wie im Melde-Skript.
    private let ordner = ProcessInfo.processInfo.environment["SESSCUE_ORDNER"].map { URL(fileURLWithPath: $0) }
        ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/SessCue")
    private var datei: URL { ordner.appendingPathComponent("meldungen.jsonl") }
    private var liste: [ListenEintrag] = []         // Claude und Codex
    private var claudeListe: [ListenEintrag] = []   // der letzten gelungenen Abfrage
    private let codex = Codex()
    private var codexSitzungen: [CodexSitzung] = []
    private var offenBis: [String: Double] = [:]    // letzte Abfrage, bei der die Sitzung noch ein Fenster hatte
    private var fehler: String?             // der letzten Abfrage; nur eine gelungene löscht ihn
    private var gelesen: (groesse: UInt64, meldungen: [Meldung]) = (0, [])
    private var programme: [String: String] = [:]
    private var antworten: URL { ordner.appendingPathComponent("antworten") }
    private var saetze: [String: (zeit: Double, text: String?)] = [:]      // je Sitzung zum jüngsten gelesenen `Stop`
    private let start = Date().timeIntervalSince1970
    private var waechter: DispatchSourceFileSystemObject?
    private var uhr: DispatchSourceTimer?
    private var claude: String?, naechsteSuche = Date.distantPast

    /// Legt Ordner, Melde-Skript und Datei an, kürzt alte Meldungen, beginnt mit der Abfrage.
    func start(skript: URL?) {
        schlange.async { [self] in
            let fm = FileManager.default
            try? fm.createDirectory(at: ordner, withIntermediateDirectories: true)
            if let skript, let d = try? Data(contentsOf: skript) {
                let ziel = ordner.appendingPathComponent("meldung.sh")
                try? d.write(to: ziel, options: .atomic)
                try? fm.setAttributes([.posixPermissions: 0o755], ofItemAtPath: ziel.path)
            }
            try? fm.removeItem(at: antworten); antwortenOrdner()
            if !fm.fileExists(atPath: datei.path) { fm.createFile(atPath: datei.path, contents: nil) }
            codex.pruefe()
            fehler = holeListe(); _ = stelleZusammen()
            if fehler == nil {      // ohne Liste nicht kürzen: sonst ginge das jüngste Ereignis lebender Sitzungen verloren
                let alt = meldungen(), kurz = kuerze(alt, jetzt: Date().timeIntervalSince1970, behalten: Set(liste.map(\.sessionId)))
                if kurz.count < alt.count {
                    let k = JSONEncoder(); let zeilen = kurz.compactMap { try? k.encode($0) }.map { String(decoding: $0, as: UTF8.self) + "\n" }
                    try? zeilen.joined().write(to: datei, atomically: true, encoding: .utf8)
                }
            }
            melde()
            beobachte()
            let t = DispatchSource.makeTimerSource(queue: schlange)
            t.schedule(deadline: .now() + 5, repeating: 5)
            t.setEventHandler { [self] in aktualisiere() }
            t.resume(); uhr = t
        }
    }

    /// Angetippt: Fenster holen, „gesehen“ festhalten. Nur Kennungen aus der aktuellen Liste.
    func tipp(_ id: String) {
        let zeit = Date().timeIntervalSince1970     // vor dem Warten: Was danach fertig wird, hat er noch nicht gesehen
        schlange.async { [self] in
            guard let e = liste.first(where: { $0.sessionId == id }) else { return }
            let p = programm(e) ?? Fenster.zuletzt
            DispatchQueue.main.async { Fenster.hole(id: id, ordner: e.cwd, programm: p, farbe: Werte.farbe(e.cwd.map(projektOrdner))) }
            if var z = try? JSONEncoder().encode(Meldung(zeit: zeit, sitzung: id, ordner: e.cwd, ereignis: "gesehen")) {
                z.append(10)
                let fd = open(datei.path, O_WRONLY | O_APPEND)     // der Hook hängt gleichzeitig an
                if fd >= 0 { _ = z.withUnsafeBytes { write(fd, $0.baseAddress!, $0.count) }; close(fd) }
            }
            melde()
            schlange.asyncAfter(deadline: .now() + 3.2) { [self] in melde() }
        }
    }

    func auffrischen() { schlange.async { [self] in aktualisiere() } }

    private func aktualisiere() { fehler = holeListe(); melde() }

    /// Meldungen und Codex-Zustände aus demselben Augenblick: Sonst klingelte eine fertige Antwort als „Freigabe“.
    private func stelleZusammen() -> [Meldung] {
        let alle = meldungen()
        codexSitzungen = codex.sitzungen(alle)
        liste = claudeListe + codexEintraege(codexSitzungen, meldungen: alle)
        return alle
    }

    /// Nach „Verbinden“ oder „Trennen“ bei Codex.
    func codexGeaendert() { schlange.async { [self] in codex.pruefe(); aktualisiere() } }

    private func melde() {
        let alle = stelleZusammen()
        leseAntworten(alle)
        neu?(baueZustand(liste: liste, meldungen: bereinigt(alle, codex: codexSitzungen), jetzt: Date().timeIntervalSince1970, ort: { [self] in ort($0) }, saetze: saetze, fehler: fehler, auswahl: Auswahl(rawValue: Werte.wert("auswahl", nil)) ?? .offene,
                         zwoelfStunden: DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current)?.contains("a") == true),
             Dictionary(liste.compactMap { e in e.cwd.map { (e.sessionId, projektOrdner($0)) } }, uniquingKeysWith: { a, _ in a }))
    }

    private func ort(_ e: ListenEintrag) -> String {
        guard let p = programm(e) ?? Fenster.zuletzt else { return "" }
        let name = URL(fileURLWithPath: p).deletingPathExtension().lastPathComponent
        return ["Claude": t("Claude-App", "Claude app"), "Visual Studio Code": "VS Code"][name] ?? name
    }

    // MARK: Worum es geht

    /// Der Hook legt Antworten nur ab, solange dieser Ordner da ist.
    private func antwortenOrdner() {
        if Werte.zeigtIrgendwo { try? FileManager.default.createDirectory(at: antworten, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700]) }
        else { try? FileManager.default.removeItem(at: antworten); saetze = [:] }
        for e in liste where !Werte.wert("zeigen", e.cwd.map(projektOrdner)) { saetze[e.sessionId]?.text = nil }
    }
    func zeigenGeaendert() { schlange.async { [self] in antwortenOrdner(); melde() } }
    func beende() { schlange.sync { try? FileManager.default.removeItem(at: antworten) } }

    /// Liest jede abgelegte Antwort einmal und löscht sie, aber erst, wenn auch die Zeile ihres `Stop` da ist.
    private func leseAntworten(_ alle: [Meldung]) {
        for u in (try? FileManager.default.contentsOfDirectory(at: antworten, includingPropertiesForKeys: nil)) ?? [] {
            let id = u.lastPathComponent
            guard let stop = alle.last(where: { $0.sitzung == id && $0.ereignis == "Stop" }), stop.zeit > start, stop.zeit != saetze[id]?.zeit else {
                // Ein beendeter Hilfslauf schafft die Zeile zum Text manchmal nicht mehr: Er soll nicht liegen bleiben.
                if let d = (try? u.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate, Date().timeIntervalSince(d) > 60 { try? FileManager.default.removeItem(at: u) }
                continue
            }
            if stop.quelle == "codex", !liste.contains(where: { $0.sessionId == id }) { try? FileManager.default.removeItem(at: u); continue }     // Hilfslauf: ungelesen weg
            // Der Ordner aus der Liste, wie beim Rechtsklick: Der Hook nennt den, in den Claude gerade gewechselt ist.
            let zeigen: Bool = Werte.wert("zeigen", (liste.first { $0.sessionId == id }?.cwd ?? stop.ordner).map(projektOrdner))
            saetze[id] = (stop.zeit, zeigen ? (try? String(contentsOf: u, encoding: .utf8)).flatMap { satz(aus: $0) } : nil)
            try? FileManager.default.removeItem(at: u)
        }
    }

    /// Die Datei wird nur angehängt: Bei gleicher Größe genügt das schon Gelesene.
    private func meldungen() -> [Meldung] {
        let groesse = (try? FileManager.default.attributesOfItem(atPath: datei.path)[.size] as? UInt64) ?? 0
        if groesse != gelesen.groesse { gelesen = (groesse, leseMeldungen((try? String(contentsOf: datei, encoding: .utf8)) ?? "")) }
        return gelesen.meldungen
    }

    private func beobachte() {
        waechter?.cancel()
        let fd = open(datei.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let w = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .extend, .delete, .rename], queue: schlange)
        w.setEventHandler { [self] in
            if !w.data.isDisjoint(with: [.delete, .rename]) { beobachte() }
            aktualisiere()
        }
        w.setCancelHandler { close(fd) }
        w.resume(); waechter = w
    }

    // MARK: Claude Code

    /// Füllt `claudeListe`; gibt bei Misserfolg den Text für die Tafel zurück.
    private func holeListe() -> String? {
        guard let claude = findeClaude() else { return t("Claude Code nicht gefunden", "Claude Code not found") }
        let p = Process(), rohr = Pipe(), beginn = Date().timeIntervalSince1970
        p.executableURL = URL(fileURLWithPath: claude); p.arguments = ["agents", "--json"]
        p.currentDirectoryURL = FileManager.default.homeDirectoryForCurrentUser
        // Mit npm eingerichtet braucht es `node`. Das liegt meist daneben, der Suchpfad einer App kennt es aber nicht.
        p.environment = ProcessInfo.processInfo.environment.merging(["PATH": "\((claude as NSString).deletingLastPathComponent):/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"]) { $1 }
        p.standardOutput = rohr; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
        do { try p.run() } catch { return t("Claude Code startet nicht", "Claude Code won’t start") }
        let abbruch = DispatchWorkItem { kill(p.processIdentifier, SIGKILL) }   // vor den 15 Sekunden, nach denen das iPad auflegt
        DispatchQueue.global().asyncAfter(deadline: .now() + 6, execute: abbruch)
        let d = rohr.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit(); abbruch.cancel()
        guard p.terminationStatus == 0, let l = try? JSONDecoder().decode([ListenEintrag].self, from: d) else { return t("Claude Code antwortet nicht", "Claude Code isn’t responding") }
        claudeListe = l.map { ergaenze($0, beginn) }
        offenBis = offenBis.filter { o in l.contains { $0.sessionId == o.key } }
        return nil
    }

    /// Was `claude agents` nicht sagt: ob ein Fenster offen ist, ob sie in der Claude-App läuft und wann zuletzt etwas eingegeben wurde.
    /// Steht nur in Claudes eigenen Dateien. Fehlt es dort, gilt die Sitzung als offen.
    private func ergaenze(_ e: ListenEintrag, _ zeit: Double) -> ListenEintrag {
        var e = e
        e.werkzeug = codex.verbunden ? "Claude" : nil
        if let pid = e.pid {
            struct Datei: Decodable { var sessionId: String; var entrypoint: String?; var unwatched: Bool?; var promptedAt: Double? }
            let u = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/sessions/\(pid).json")
            if let d = (try? Data(contentsOf: u)).flatMap({ try? JSONDecoder().decode(Datei.self, from: $0) }), d.sessionId == e.sessionId {
                e.offen = d.unwatched != true; e.app = d.entrypoint == "claude-desktop"; e.zuletzt = d.promptedAt.map { $0 / 1000 }
            } else if let alt = claudeListe.first(where: { $0.sessionId == e.sessionId }) {     // gerade halb geschrieben
                e.offen = alt.offen; e.app = alt.app; e.zuletzt = alt.zuletzt
            }
        } else { e.offen = false }
        if e.offen { offenBis[e.sessionId] = zeit } else { e.geschlossen = offenBis[e.sessionId] ?? start }
        return e
    }

    /// Erst die üblichen Orte, dann das Claude Code in der Claude-App, zuletzt die Shell des Nutzers: Sie kennt auch npm, nvm, Volta und Ähnliches.
    private func findeClaude() -> String? {
        let fm = FileManager.default, heim = fm.homeDirectoryForCurrentUser.path
        if let c = claude, fm.isExecutableFile(atPath: c) { return c }
        claude = ["\(heim)/.local/bin/claude", "/opt/homebrew/bin/claude", "/usr/local/bin/claude", "\(heim)/.claude/local/claude"].first(where: fm.isExecutableFile)
        if claude == nil, Date() > naechsteSuche {
            naechsteSuche = Date() + 60
            claude = claudeInDerApp("\(heim)/Library/Application Support/Claude") ?? claudeAusShell()
        }
        return claude
    }
    private func claudeInDerApp(_ ordner: String) -> String? {
        let fm = FileManager.default
        for a in ((try? fm.contentsOfDirectory(atPath: ordner)) ?? []).filter({ $0.hasPrefix("claude-code") }).sorted() {
            for b in ((try? fm.contentsOfDirectory(atPath: "\(ordner)/\(a)")) ?? []).sorted(by: { $0.compare($1, options: .numeric) == .orderedDescending }) {
                let c = "\(ordner)/\(a)/\(b)/claude.app/Contents/MacOS/claude"
                if fm.isExecutableFile(atPath: c) { return c }
            }
        }
        return nil
    }
    private func claudeAusShell() -> String? {
        let p = Process(), rohr = Pipe()
        p.executableURL = URL(fileURLWithPath: ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"); p.arguments = ["-ilc", "command -v claude"]
        p.standardOutput = rohr; p.standardError = FileHandle.nullDevice; p.standardInput = FileHandle.nullDevice
        guard (try? p.run()) != nil else { return nil }
        let abbruch = DispatchWorkItem { kill(p.processIdentifier, SIGKILL) }
        DispatchQueue.global().asyncAfter(deadline: .now() + 5, execute: abbruch)
        p.waitUntilExit(); abbruch.cancel()
        // Nur lesen, was da ist: Ein Hintergrunddienst aus der Shell-Einrichtung hielte die Leitung sonst offen.
        let fd = rohr.fileHandleForReading.fileDescriptor; _ = fcntl(fd, F_SETFL, O_NONBLOCK)
        var puffer = [UInt8](repeating: 0, count: 65536); let n = read(fd, &puffer, puffer.count)
        return String(decoding: puffer.prefix(max(0, n)), as: UTF8.self).split(separator: "\n").map(String.init).last { $0.hasPrefix("/") && FileManager.default.isExecutableFile(atPath: $0) }
    }

    /// Pfad der App, in der die Sitzung läuft; je Prozess einmal nachgesehen.
    private func programm(_ e: ListenEintrag) -> String? {
        if e.werkzeug == "Codex" { return e.app ? Fenster.codexApp : nil }
        guard let pid = e.pid else { return nil }
        let k = "\(pid) \(e.sessionId)"
        if let p = programme[k] { return p }
        guard let p = Fenster.programm(ueber: pid) else { return nil }
        programme[k] = p
        if !p.hasSuffix(Fenster.claudeApp), Fenster.imTerminal(pid) { Fenster.zuletzt = p }
        return p
    }
}
