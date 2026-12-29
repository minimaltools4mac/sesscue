import Foundation
import Naht

/// Ein Gerät am Kabel: eigener Thread, eine stehende Verbindung zu seinem Web-Inspektor, höchstens eine Seite.
/// Was nicht ausdrücklich zur Hauptwarteschlange gehört, benutzt nur der eigene Thread.
final class Geraet: Anzeige {
    private enum Zweck { case probe, ruf, teil(lauf: Int, skriptDerSeite: Bool, letzter: Bool) }

    // Hauptwarteschlange
    private weak var quelle: Geraete?
    private(set) var name = t("Gerät", "Device"), lage = Lage.verbindet
    private var schreibLauf = 0

    // Zwischen beiden
    private let sperre = NSLock()
    private var auftraege: [() throws -> Void] = [], abgesteckt = false
    private var wecker: [Int32] = [-1, -1]

    // Eigener Thread
    private let nummer: Int, serie: String, startseite: String
    private var alt = false, stummAufgelegt = 0, zuletzt = Lage.verbindet
    private var rohr: Rohr?, inspektor = Inspektor(alt: false), programme = Programme()
    private var seite: Seite?, nr = 0
    private var gemieden: [String: Set<Int>] = [:]                      // Seiten, die sich als fremd herausgestellt haben, je Programm
    private var offen: (nr: Int, seit: Double, zweck: Zweck)?           // höchstens eine Frage an die Seite ist unterwegs
    private var schlange: [(js: String, zweck: Zweck)] = []
    private var schreibt: (lauf: Int, gut: Bool, fertig: (Bool) -> Void)?
    private var erklaert: [String: Set<Int>] = [:], anleitungen: [Int: Seite] = [:]     // leere Seiten mit der Anleitung; Frage-Nummer → Seite

    init(_ nummer: Int, serie: String, startseite: String, quelle: Geraete) {
        self.nummer = nummer; self.serie = serie; self.quelle = quelle
        self.startseite = "data:text/html;charset=utf-8;base64," + Data(startseite.utf8).base64EncodedString()
        pipe(&wecker); for w in wecker { _ = fcntl(w, F_SETFL, O_NONBLOCK) }
    }
    deinit { for w in wecker { close(w) } }

    func start() { Thread.detachNewThread { [self] in while !istAb { autoreleasepool { runde() } }; try? erledige() } }
    func steckeAb() { sperre.withLock { abgesteckt = true }; wecke() }
    private var istAb: Bool { sperre.withLock { abgesteckt } }

    // MARK: Anzeige (Hauptwarteschlange)

    var kennung: String { serie }

    func schreibe(_ html: String, fertig: @escaping (Bool) -> Void) {
        schreibLauf += 1
        let lauf = schreibLauf
        auftrag { [self] in
            guard istBereit else { return }
            seite!.stand = .bereit                                      // was die alte Seite noch meldet, gilt nicht der neuen
            let (ohne, skripte) = trenneSkripte(html)
            let teile = ["document.open();document.write(\(jsText(ohne)));document.close();\(Huelle.skript)"] + skripte
            schlange = teile.enumerated().map { i, js in
                (Seite.geprueft(js, alt: alt), .teil(lauf: lauf, skriptDerSeite: i > 0, letzter: i == teile.count - 1))
            }
            schreibt = (lauf, true, { [weak self] g in if self?.schreibLauf == lauf { fertig(g) } })
            try weiter()
        }
    }

    func rufe(_ js: String) {
        auftrag { [self] in
            guard schreibt != nil || seite?.stand == .geschrieben else { return }       // noch nichts da, worauf es wirken könnte
            schlange.append((Seite.geprueft(js, alt: alt, mitHuelle: true), .ruf)); try weiter()
        }
    }

    private func auftrag(_ a: @escaping () throws -> Void) { sperre.withLock { if !abgesteckt { auftraege.append(a) } }; wecke() }
    private func wecke() { _ = write(wecker[1], "1", 1) }

    // MARK: Verbinden

    private func runde() {
        var pause = 10.0                                                // so lange bremst das Gerät einen schnellen Neustart des Dienstes
        do { try verbinde() } catch Fehler.keineKopplung { setze(.vertrautNicht); pause = 3 } catch {}
        vergiss(); rohr = nil; programme = Programme(); gemieden = [:]; erklaert = [:]; anleitungen = [:]
        if [.zeigt, .wartetAufSymbol, .wartetAufSeite].contains(zuletzt) { setze(.verbindet) }
        let ende = zeit() + pause
        while !istAb, zeit() < ende {
            var w = pollfd(fd: wecker[0], events: Int16(POLLIN), revents: 0)
            poll(&w, 1, Int32(max(0, ende - zeit()) * 1000) + 1)
            try? erledige()
        }
    }

    private func verbinde() throws {
        let anmeldung = try Lockdown(nummer)
        let version = try anmeldung.wert("ProductVersion") ?? "?"
        if let n = try anmeldung.wert("DeviceName") { DispatchQueue.main.async { [self] in if name != n { name = n; quelle?.neueLage() } } }
        guard let haupt = Int(version.prefix { $0 != "." }), [9, 16, 17].contains(haupt) else { return setze(.nichtErprobt(version)) }
        guard let paar = try Usbmuxd.kopplung(serie) else { throw Fehler.keineKopplung }
        do { try anmeldung.sitzung(paar) } catch Fehler.abgelehnt(let f) where f != "PasswordProtected" { throw Fehler.keineKopplung }
        if zuletzt == .vertrautNicht { setze(.verbindet) }
        alt = haupt == 9; inspektor = Inspektor(alt: alt)
        let (r, verschluesselt) = try anmeldung.dienst("com.apple.webinspector")
        var stumm = true
        do {
            if verschluesselt { try r.verschluessele(paar) }
            rohr = r
            try sende("_rpc_reportIdentifier:")
            while !istAb {
                // Ohne offene Frage gibt es keine Frist: Dann weckt nur das Gerät oder ein Auftrag
                try autoreleasepool {       // sonst bliebe jede Nachricht im Speicher, bis das Kabel gezogen wird
                    let d = try r.lies(offen == nil ? 60 : 1, wecker: wecker[0])
                    for n in try inspektor.nimm(d) {
                        if stumm { stumm = false; stummAufgelegt = 0; setze(wartet) }
                        try verarbeite(n)
                    }
                    try erledige(); try pruefeFristen()
                }
            }
        } catch Fehler.aufgelegt where stumm {
            stummAufgelegt += 1
            if stummAufgelegt >= 2 { setze(.schalterAus) }
            throw Fehler.aufgelegt
        }
    }

    private var wartet: Lage { alt ? .wartetAufSymbol : .wartetAufSeite }

    private func setze(_ l: Lage) {
        guard l != zuletzt else { return }
        zuletzt = l
        DispatchQueue.main.async { [self] in lage = l; quelle?.neueLage() }
    }

    private func erledige() throws {
        var b = [UInt8](repeating: 0, count: 64)
        while read(wecker[0], &b, 64) > 0 {}
        for a in sperre.withLock({ let a = auftraege; auftraege = []; return a }) { try a() }
    }

    private func pruefeFristen() throws {
        if let o = offen, zeit() - o.seit > 6 { if case .probe = o.zweck { return }; try beginneNeu() }
    }

    // MARK: Was das Gerät meldet

    private func verarbeite(_ n: Nachricht) throws {
        let programm = n.inhalt["WIRApplicationIdentifierKey"] as? String ?? ""
        switch n.art {
        case "_rpc_applicationDisconnected:":                          // z. B. Home-Taste bei iOS 9
            programme.entferne(programm); gemieden[programm] = nil
            if seite?.programm == programm { vergiss() }
        case "_rpc_applicationSentListing:": try seitenliste(programm, n.inhalt["WIRListingKey"] as? [String: Any] ?? [:])
        case "_rpc_applicationSentData:":
            if let d = n.inhalt["WIRMessageDataKey"] as? Data { try hoere(d, fuer: n.inhalt["WIRDestinationKey"] as? String) }
        default:
            for p in programme.merke(n, zu: Programme.safari) + (alt ? programme.merke(n, zu: Programme.symbol) : []) { try frageSeiten(p) }
        }
    }

    private func frageSeiten(_ programm: String) throws { try sende("_rpc_forwardGetListing:", ["WIRApplicationIdentifierKey": programm]) }

    private func seitenliste(_ programm: String, _ liste: [String: Any]) throws {
        if alt { try erklaere(programm, programme.leere(programm, liste)) }
        let ziele = programme.ziele(programm, liste, alt: alt)
        gemieden[programm]?.formIntersection(ziele)
        if let s = seite, s.programm == programm, !ziele.contains(s.nummer) {
            try verlasse(s)                                             // geschlossen oder zu einer anderen Adresse gewechselt
        }
        // Die jüngste leere Seite gilt: Wer die Adresse noch einmal öffnet, will sie dort sehen und nicht in einem Tab im Hintergrund
        guard let n = ziele.last(where: { gemieden[programm]?.contains($0) != true }) else { return }
        if let s = seite, s.programm == programm ? n <= s.nummer : s.stand != .wartet || zeit() - s.seit < 6 { return }
        if let s = seite { try verlasse(s) }                            // abmelden, sonst ließe sie sich später nicht wieder einrichten
        let s = Seite(programm: programm, nummer: n)
        seite = s; try richteEin(s)
        if alt { try beginneNeu() }                                     // „neu“ nennt erst sein Ziel
    }

    private func hoere(_ daten: Data, fuer absender: String?) throws {
        guard let m = Meldung(daten, alt: alt) else { return }
        if case .antwort(let n, _, _) = m, let s = anleitungen.removeValue(forKey: n) { return try sende("_rpc_forwardDidClose:", an(s)) }
        guard let s = seite, absender == nil || absender == s.absender else { return }
        switch m {
        case .ziel(let z): if z != s.ziel { seite!.ziel = z; try beginneNeu() }
        case .konsole(let text): gibWeiter(seite!.meldet(text))
        case .nochmal: gibWeiter(seite!.meldet())                       // zweimal dieselbe Karte angetippt
        case .antwort(let n, let wert, let gescheitert):
            guard let o = offen, o.nr == n else { return }
            offen = nil
            let bestanden = wert == "gut" || wert == "fehler"
            switch o.zweck {
            case _ where wert == "fremd": return try meide(s)
            case .probe:
                guard wert == "gut", !gescheitert else { return try meide(s) }
                // Erst löschen, dann einschalten: Sonst kämen alte Tipps noch einmal
                try befehl("Console.clearMessages", auf: s); try befehl("Console.enable", auf: s)
                seite!.stand = .bereit; setze(.zeigt)
                DispatchQueue.main.async { [self] in quelle?.bereit?(self) }
            case .ruf: if !bestanden { return try beginneNeu() }         // Hülle weg oder unklar: erst wieder ausdrücklich prüfen
            case .teil(let lauf, let skriptDerSeite, let letzter):
                // Ohne Wert lief nichts. Bei einem Skript der Seite ist das ein Schreibfehler darin, sonst ist die Seite nicht unsere.
                guard bestanden || (skriptDerSeite && gescheitert) else { return try meide(s) }
                guard schreibt?.lauf == lauf else { break }              // Antwort auf ein abgelöstes `schreibe`
                if bestanden { seite!.stand = .geschrieben }             // ab dem HTML; Skripte der Seite dürfen schon melden
                if wert != "gut" { schreibt!.gut = false }
                if letzter, let s = schreibt { schreibt = nil; DispatchQueue.main.async { s.fertig(s.gut) } }
            }
            try weiter()
        }
    }

    private func gibWeiter(_ json: String?) {
        if let json { DispatchQueue.main.async { [self] in quelle?.gemeldet?(self, json) } }
    }

    // MARK: Die Seite

    private var istBereit: Bool { seite.map { $0.stand != .wartet } == true }

    /// Fragt die Seite, ob sie da ist; erst ihre Antwort macht sie (wieder) bereit. Solange geht nichts anderes hinaus.
    private func beginneNeu() throws {
        meldeWeg()
        guard let s = seite else { return }
        offen = (try rechne(Seite.geprueft("", alt: alt), auf: s), zeit(), .probe)
    }

    private func meldeWeg() {
        offen = nil; schlange = []; schreibt = nil
        guard istBereit else { return }
        seite!.stand = .wartet; setze(wartet)
        DispatchQueue.main.async { [self] in quelle?.weg?(self) }
    }

    private func vergiss() { meldeWeg(); seite = nil }
    private func meide(_ s: Seite) throws { gemieden[s.programm, default: []].insert(s.nummer); try verlasse(s); try frageSeiten(s.programm) }
    private func verlasse(_ s: Seite) throws { vergiss(); try sende("_rpc_forwardDidClose:", an(s)) }

    private func weiter() throws {
        guard let s = seite, istBereit, offen == nil, !schlange.isEmpty else { return }
        let (js, zweck) = schlange.removeFirst()
        offen = (try rechne(js, auf: s), zeit(), zweck)
    }

    /// iOS 9: In eine leere Safari-Seite kommen von selbst die vier Schritte, mit denen das Startsymbol entsteht. Je Seite einmal, solange sie leer ist;
    /// leere Fenster, die eine Webseite geöffnet oder schon gefüllt hat, bleiben unberührt.
    private func erklaere(_ programm: String, _ leere: [Int]) throws {
        erklaert[programm]?.formIntersection(leere)
        for n in leere where erklaert[programm, default: []].insert(n).inserted {
            let s = Seite(programm: programm, nummer: n)
            try richteEin(s)
            anleitungen[try rechne("location.href==='about:blank'&&!window.opener&&!(document.body&&document.body.firstChild)&&setTimeout(function(){location.href=\(jsText(startseite))},50)", auf: s)] = s
        }
    }

    // MARK: Senden

    private func an(_ s: Seite) -> [String: Any] { ["WIRApplicationIdentifierKey": s.programm, "WIRPageIdentifierKey": s.nummer, "WIRSenderKey": s.absender] }
    private func richteEin(_ s: Seite) throws { try sende("_rpc_forwardSocketSetup:", an(s).merging(["WIRAutomaticallyPause": false]) { a, _ in a }) }

    /// Führt JavaScript aus und liefert die Nummer, unter der die Antwort kommt.
    private func rechne(_ js: String, auf s: Seite) throws -> Int {
        let n = try befehl("Runtime.evaluate", ["expression": js, "returnByValue": true], auf: s)
        if !alt { try befehl("Runtime.evaluate", ["expression": "1"], auf: s) }     // ohne etwas Kleines hinterher bleibt Großes liegen
        return n
    }

    @discardableResult private func befehl(_ methode: String, _ werte: [String: Any] = [:], auf s: Seite) throws -> Int {
        nr += 1
        var b: [String: Any] = ["id": nr, "method": methode, "params": werte]
        if !alt { b = ["id": nr, "method": "Target.sendMessageToTarget", "params": ["targetId": s.ziel ?? "", "message": String(decoding: try JSONSerialization.data(withJSONObject: b), as: UTF8.self)]] }
        try sende("_rpc_forwardSocketData:", an(s).merging(["WIRSocketDataKey": try JSONSerialization.data(withJSONObject: b)]) { a, _ in a })
        return nr
    }

    private func sende(_ art: String, _ inhalt: [String: Any] = [:]) throws {
        guard let rohr else { throw Fehler.aufgelegt }
        try rohr.sende(inspektor.verpacke(art, inhalt))
    }
}
