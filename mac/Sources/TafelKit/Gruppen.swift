import Foundation

/// Ordner ohne den Arbeitsbaum-Teil: VS Code zeigt immer den Hauptordner.
public func projektOrdner(_ cwd: String) -> String {
    guard let schnitt = cwd.range(of: "/.claude/worktrees/") else { return cwd }
    return String(cwd[..<schnitt.lowerBound])
}

public func projektName(_ cwd: String) -> String {
    (projektOrdner(cwd) as NSString).lastPathComponent
}

public func leseMeldungen(_ text: String) -> [Meldung] {
    let leser = JSONDecoder()
    return text.utf8.split(separator: UInt8(ascii: "\n")).compactMap { try? leser.decode(Meldung.self, from: Data($0)) }
}

private let antwortEreignisse: Set<String> = ["UserPromptSubmit", "Stop", "StopFailure"]

/// Stelle der jüngsten passenden Meldung; bei gleicher Zeit gilt die spätere Zeile.
func juengste(_ meldungen: [Meldung], wo passt: (Meldung) -> Bool) -> Int? {
    var beste: Int?
    for (i, m) in meldungen.enumerated() where passt(m) && m.zeit >= (beste.map { meldungen[$0].zeit } ?? m.zeit) { beste = i }
    return beste
}

/// Behält 7 Tage, für Kennungen in `behalten` dazu das jüngste Ereignis, das jüngste „gesehen“ und den jüngsten Abbruch (Codex).
public func kuerze(_ meldungen: [Meldung], jetzt: Double, behalten: Set<String>) -> [Meldung] {
    var bleibt = Set<Int>()
    for id in behalten {
        if let i = juengste(meldungen, wo: { $0.sitzung == id && antwortEreignisse.contains($0.ereignis) }) { bleibt.insert(i) }
        for art in ["gesehen", "Interrupt"] {
            if let i = juengste(meldungen, wo: { $0.sitzung == id && $0.ereignis == art }) { bleibt.insert(i) }
        }
    }
    return meldungen.enumerated().filter { jetzt - $1.zeit <= 7 * 86400 || bleibt.contains($0) }.map(\.element)
}

/// Rangtabelle: Die erste passende Regel gilt.
/// `saetze`: je Sitzung der Satz und die Zeit des `Stop`, zu dem er gehört.
public func baueZustand(liste: [ListenEintrag], meldungen: [Meldung], jetzt: Double, ort: (ListenEintrag) -> String,
                        saetze: [String: (zeit: Double, text: String?)] = [:], fehler: String? = nil, auswahl: Auswahl = .alle, zone: TimeZone = .current,
                        zwoelfStunden: Bool = false) -> Zustand {
    let jeSitzung = Dictionary(grouping: meldungen.filter { $0.sitzung != nil }, by: { $0.sitzung! })
    var karten: [Zustand.Sitzung] = []

    for e in liste {
        let eigene = jeSitzung[e.sessionId] ?? []
        func letzte(_ passt: (Meldung) -> Bool) -> Meldung? { juengste(eigene, wo: passt).map { eigene[$0] } }

        if e.pid == nil, e.werkzeug != "Codex" {
            guard e.state == "blocked", let m = letzte({ $0.ereignis != "gesehen" }), jetzt - m.zeit <= 48 * 3600 else { continue }
        }

        let ereignis = letzte { antwortEreignisse.contains($0.ereignis) }
        let stop = letzte { $0.ereignis == "Stop" }
        let eingabe = letzte { $0.ereignis == "UserPromptSubmit" }
        // Nur ein Hinweis nach dem jüngsten Ereignis: Eine erledigte Freigabe zählt nicht mehr.
        let hinweis = letzte { $0.ereignis == "Notification" && $0.zeit >= (ereignis?.zeit ?? 0) }
        let gesehen = letzte { $0.ereignis == "gesehen" }
        let getippt = gesehen.map { jetzt - $0.zeit <= 3 } ?? false
        /// Wann er sie seitdem zum ersten Mal angetippt hat (nochmaliges Antippen zählt nicht).
        func erstGesehen(seit zeit: Double) -> Double? { eigene.filter { $0.ereignis == "gesehen" && $0.zeit >= zeit }.map(\.zeit).min() }
        // Fertige Antwort dieses Laufs.
        let fertig = ereignis.flatMap { $0.ereignis == "Stop" && $0.zeit > (e.startedAt ?? 0) / 1000 ? $0 : nil }
        let fertigGesehen = fertig.flatMap { erstGesehen(seit: $0.zeit) }
        var offen = false

        let gruppe: String, seit: Double?
        var grund: String?
        if e.status == "waiting" || e.state == "blocked" {
            let freigabe = e.waitingFor.map { ["permission prompt", "sandbox request", "worker request"].contains($0) }
                ?? (hinweis?.art == "permission_prompt")
            (gruppe, grund) = ("dran", freigabe ? "freigabe" : "antwort")
            seit = ereignis?.ereignis == "UserPromptSubmit" ? hinweis?.zeit : (ereignis ?? hinweis)?.zeit
        } else if e.status == "idle", ereignis?.ereignis == "StopFailure" {
            (gruppe, grund, seit) = ("dran", "fehler", ereignis?.zeit)
        } else if e.status == "busy", e.state == "working" || (ereignis?.ereignis == "Stop"
                    && !Set(ereignis?.helfer ?? []).isDisjoint(with: ["subagent", "workflow", "monitor"])) {
            // „working“ ohne „busy“ heißt nur, dass eine Zeitschaltuhr gestellt ist.
            (gruppe, grund, seit) = ("arbeitet", nil, eingabe?.zeit)
        } else if let fertig, jetzt - (fertigGesehen ?? jetzt) <= 3 {
            (gruppe, grund, seit) = ("dran", "fertig", fertig.zeit)
        } else if e.status == "busy", ereignis?.ereignis != "Stop", hinweis?.art != "idle_prompt" {
            // „busy“ hält auch ein liegen gebliebener Hintergrundbefehl; `idle_prompt` sagt, dass sie auf eine Eingabe wartet.
            (gruppe, grund, seit) = ("arbeitet", nil, eingabe?.zeit)
        } else {
            (gruppe, grund, seit) = ("ruht", nil, stop?.zeit)
            offen = fertigGesehen.map { jetzt - $0 <= 3 * 3600 } ?? false
        }

        // Die jüngste Meldung seit der letzten Eingabe; `idle_prompt` erinnert nur an dieselbe Antwort.
        let anlass = gruppe != "dran" ? nil : letzte {
            $0.zeit >= (eingabe?.zeit ?? 0) && ($0.ereignis.hasPrefix("Stop") || ($0.ereignis == "Notification" && $0.art != "idle_prompt"))
        }?.zeit
        var satz: String?
        if let anlass, grund == "fertig" || grund == "antwort", let s = saetze[e.sessionId], s.zeit == anlass { satz = s.text }
        if satz?.hasSuffix("?") == true { grund = "antwort" }

        let zugeklappt = !auswahl.zeigt(e, gruppe: gruppe, grund: grund, gearbeitet: max(e.zuletzt ?? 0, ereignis?.zeit ?? 0),
                                        anlass: anlass, erstGesehen: anlass.flatMap { erstGesehen(seit: $0) }, jetzt: jetzt)
        let projekt = projektName(e.cwd ?? "")
        karten.append(.init(id: e.sessionId, projekt: projekt, name: e.name ?? projekt, ort: ort(e),
                            gruppe: gruppe, grund: grund, seit: seit.map { Int($0) }, getippt: getippt, offen: offen,
                            satz: zugeklappt ? nil : satz, anlass: anlass.flatMap { !zugeklappt && $0 > (gesehen?.zeit ?? 0) ? $0 : nil },
                            zugeklappt: zugeklappt, werkzeug: e.werkzeug))
    }

    func rang(_ s: Zustand.Sitzung) -> Int {
        if s.zugeklappt { return 5 }
        switch s.gruppe {
        case "dran": return s.grund == "fertig" ? 1 : 0
        case "arbeitet": return 2
        default: return s.offen ? 3 : 4
        }
    }
    karten.sort { (rang($0), -($0.seit ?? 0)) < (rang($1), -($1.seit ?? 0)) }

    let uhr = DateFormatter()
    uhr.locale = Locale(identifier: "en_US_POSIX")
    uhr.timeZone = zone
    uhr.dateFormat = zwoelfStunden ? "h:mm" : "HH:mm"
    func uhrzeit(_ zeit: Double) -> String { uhr.string(from: Date(timeIntervalSince1970: zeit)) }

    let ton = juengste(meldungen, wo: { $0.ereignis == "Notification" || $0.ereignis == "Stop" }).map { i -> Zustand.Ton in
        let m = meldungen[i]
        let e = liste.first { $0.sessionId == m.sitzung }
        let projekt = projektName(e?.cwd ?? m.ordner ?? "")
        return .init(projekt: projekt, name: e.map { $0.name ?? projekt }, uhr: uhrzeit(m.zeit), werkzeug: e?.werkzeug)
    }
    return Zustand(zeit: Int(jetzt), uhr: uhrzeit(jetzt), fehler: fehler, ton: ton, sitzungen: karten)
}
