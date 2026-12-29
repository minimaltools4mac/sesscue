/// Eine geladene Codex-Sitzung. Alle Zeiten in Sekunden seit 1970.
public struct CodexSitzung: Sendable {
    public var id: String, name: String?, ordner: String
    public var app: Bool            // ChatGPT-App, sonst Terminal
    public var geladen: Double, zuletzt: Double
    public var dateiZeit: Double?   // letzte Änderung der Sitzungsdatei
    public var selbst: Bool         // Codex genehmigt selbst (auto_review)
    public var ende: (zeit: Double, fehler: Bool)?     // Ende der letzten Runde laut Sitzungsdatei; leer, solange eine läuft
    public init(id: String, name: String?, ordner: String, app: Bool, geladen: Double, zuletzt: Double, dateiZeit: Double?, selbst: Bool, ende: (zeit: Double, fehler: Bool)? = nil) {
        self.id = id; self.name = name; self.ordner = ordner; self.app = app
        self.geladen = geladen; self.zuletzt = zuletzt; self.dateiZeit = dateiZeit; self.selbst = selbst; self.ende = ende
    }
}

/// `meldungen` wie gelesen, nicht `bereinigt`.
public func codexEintraege(_ sitzungen: [CodexSitzung], meldungen: [Meldung]) -> [ListenEintrag] {
    sitzungen.map { s in
        // Was vor dem Laden kam, zählt nicht: Nach einem Neustart der App stünde sonst eine alte Frage da.
        let letzte = juengste(meldungen) { $0.quelle == "codex" && $0.sitzung == s.id && $0.zeit >= s.geladen }.map { meldungen[$0] }
        let status: String
        // Nach einem Fehler oder dem Stopp-Knopf kommt nicht immer eine Meldung, aber die Sitzungsdatei nennt das Ende.
        switch s.ende?.zeit ?? 0 > letzte?.zeit ?? 0 ? nil : letzte?.ereignis {
        case "UserPromptSubmit": status = "busy"
        // Eine erteilte Freigabe meldet Codex nicht, aber die Sitzungsdatei wächst weiter.
        case "PermissionRequest": status = s.selbst || (s.dateiZeit ?? 0) - letzte!.zeit > 2 ? "busy" : "waiting"
        default: status = "idle"
        }
        var e = ListenEintrag(sessionId: s.id, cwd: s.ordner, name: s.name, status: status,
                              waitingFor: status == "waiting" ? "permission prompt" : nil, startedAt: s.geladen * 1000)
        e.app = s.app; e.zuletzt = s.zuletzt; e.werkzeug = "Codex"
        return e
    }
}

/// Übersetzt Codex-Meldungen für `baueZustand`, ergänzt Abbrüche durch Fehler und lässt die von Hilfsläufen und beendeten Sitzungen weg.
public func bereinigt(_ meldungen: [Meldung], codex: [CodexSitzung]) -> [Meldung] {
    let selbst = Dictionary(codex.map { ($0.id, $0.selbst) }, uniquingKeysWith: { a, _ in a })
    // Einen Abbruch durch einen Fehler meldet Codex nicht, er steht nur in der Sitzungsdatei.
    let fehler = codex.compactMap { s -> Meldung? in
        guard let e = s.ende, e.fehler, e.zeit >= s.geladen, !meldungen.contains(where: { $0.quelle == "codex" && $0.sitzung == s.id && $0.zeit > e.zeit }) else { return nil }
        return Meldung(zeit: e.zeit, sitzung: s.id, ordner: s.ordner, ereignis: "StopFailure", quelle: "codex")
    }
    return fehler + meldungen.compactMap { m in
        guard m.quelle == "codex" else { return m }
        guard let id = m.sitzung, let selbst = selbst[id] else { return nil }
        guard m.ereignis == "PermissionRequest" else { return m }
        var n = m
        n.ereignis = "Notification"; n.art = "permission_prompt"
        return selbst ? nil : n
    }
}
