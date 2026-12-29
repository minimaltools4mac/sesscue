import Foundation
import Naht

/// Ein anderer Connector hat den Anschluss schon geöffnet.
public struct LaeuftSchon: Error {}

/// Lauscht für Programme und bringt ihre Seiten auf die Geräte: überall die jüngste, bis jemand auf einem Gerät zu einer anderen wischt.
/// Der gesamte Zustand gehört der Hauptwarteschlange; `start()` wird dort aufgerufen.
public final class Anschluss {
    public static let standardPfad = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/SessCue Connector/socket").path

    /// Ein verbundenes Programm. Gesendet und geschlossen wird auf eigener Warteschlange: Ein hängendes hält niemanden auf.
    private final class Programm {
        let fd: Int32
        private let sendet = DispatchQueue(label: "anschluss.senden")
        var seite: String?
        var zustand: String?            // JSON-Text
        init(_ fd: Int32) { self.fd = fd }
        func sende(_ d: Data) { sendet.async { [fd] in if !Sockel.sende(fd, d) { shutdown(fd, SHUT_RDWR) } } }
        func schliesse() { sendet.async { [fd] in close(fd) } }
    }

    private final class Geraet {
        let anzeige: Anzeige
        var programm: Programm?         // dessen Seite dort steht oder gerade geschrieben wird
        var auftrag = 0                 // zählt die Schreibaufträge; nur der letzte gilt
        var geschrieben = false
        init(_ anzeige: Anzeige) { self.anzeige = anzeige }
    }

    private let quelle: Geraetequelle
    private let pfad: String
    private let dunkel: () -> Bool
    private var programme: [Programm] = []      // mit Seite, in der Reihenfolge des Wischens; das jüngste zuletzt
    private var wahl: [String: Programm] = [:]  // je Gerät, wohin dort gewischt wurde
    private var geraete: [ObjectIdentifier: Geraet] = [:]
    private var warDunkel = false
    private var uhren: [DispatchSourceTimer] = []

    public init(quelle: Geraetequelle, pfad: String, dunkel: @escaping () -> Bool) {
        self.quelle = quelle; self.pfad = pfad; self.dunkel = dunkel
    }

    public func start() throws {
        let s = try lausche()
        quelle.bereit = { [weak self] a in
            guard let self else { return }
            let g = Geraet(a)
            geraete[ObjectIdentifier(a)] = g
            schreibe(g)
        }
        quelle.weg = { [weak self] a in self?.geraete[ObjectIdentifier(a)] = nil }
        quelle.gemeldet = { [weak self] a, json in
            let d = Data(json.utf8)
            guard let self, let g = geraete[ObjectIdentifier(a)], d.count <= Sockel.hoechstens,
                  let n = (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] else { return }
            switch n["connector"] as? String {
            case "next": wechsle(g, 1)
            case "previous": wechsle(g, -1)
            default: g.programm?.sende(d)
            }
        }
        warDunkel = dunkel()
        takte(5) { [weak self] in self?.pulse() }
        takte(2) { [weak self] in
            guard let self, dunkel() != warDunkel else { return }
            pulse()
        }
        Thread.detachNewThread { [weak self] in
            while true {
                let c = accept(s, nil, nil)
                if c < 0 {
                    if errno == EBADF || errno == EINVAL { return }
                    usleep(100_000); continue
                }
                Sockel.einstellen(c)
                let p = Programm(c)
                p.sende(Data(#"{"type":"hello","app":"sesscue-connector","format":1}"#.utf8))
                Thread.detachNewThread {
                    while autoreleasepool(invoking: { () -> Bool in
                        guard let n = Sockel.nachricht(c) else { return false }
                        DispatchQueue.main.async { self?.empfange(p, n.inhalt) }
                        return true
                    }) {}
                    shutdown(c, SHUT_RDWR)
                    DispatchQueue.main.async { self?.ende(p); p.schliesse() }
                }
            }
        }
    }

    private func lausche() throws -> Int32 {
        let a = try Sockel.adresse(pfad)
        let ordner = (pfad as NSString).deletingLastPathComponent
        try FileManager.default.createDirectory(atPath: ordner, withIntermediateDirectories: true)
        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: ordner)
        if let probe = Sockel.verbinde(pfad) {
            close(probe)
            throw LaeuftSchon()
        }
        unlink(pfad)
        let s = Sockel.neu()
        guard s >= 0, Sockel.mit(a, { bind(s, $0, $1) }) == 0, listen(s, 16) == 0 else {
            let grund = String(cString: strerror(errno))
            if s >= 0 { close(s) }
            throw Sockel.Fehler("\(pfad): \(grund)")
        }
        return s
    }

    // MARK: Programme


    private func empfange(_ p: Programm, _ n: [String: Any]) {
        switch n["type"] as? String {
        case "page":
            guard let html = n["html"] as? String else { return }
            if p.seite == nil { programme.append(p) }
            p.seite = html
            gleicheAb(neu: p)
        case "state":
            guard let z = n["state"],
                  let d = try? JSONSerialization.data(withJSONObject: z, options: [.fragmentsAllowed, .withoutEscapingSlashes]) else { return }
            p.zustand = String(decoding: d, as: UTF8.self)
            geraete.values.filter { $0.programm === p && $0.geschrieben }.forEach(zeige)
        default: break
        }
    }

    private func ende(_ p: Programm) {
        programme.removeAll { $0 === p }
        wahl = wahl.filter { $0.value !== p }
        gleicheAb()
    }

    // MARK: Geräte

    private func gehoert(auf g: Geraet) -> Programm? { wahl[g.anzeige.kennung] ?? programme.last }

    /// Schreibt nur, wo etwas anderes hingehört als dort steht; `neu`: Dieses Programm hat eine neue Seite.
    private func gleicheAb(neu: Programm? = nil) {
        for g in geraete.values {
            let p = gehoert(auf: g)
            if p !== g.programm || (p != nil && p === neu) { schreibe(g) }
        }
    }

    private func wechsle(_ g: Geraet, _ schritt: Int) {
        guard programme.count > 1, let i = programme.firstIndex(where: { $0 === g.programm }) else { return }
        wahl[g.anzeige.kennung] = programme[(i + schritt + programme.count) % programme.count]
        schreibe(g)
    }

    private func schreibe(_ g: Geraet) {
        g.programm = gehoert(auf: g)
        g.auftrag += 1
        g.geschrieben = false
        let auftrag = g.auftrag
        g.anzeige.schreibe(g.programm?.seite ?? Huelle.leer) { [weak self, weak g] _ in     // auch bei falsch weiter
            guard let self, let g, g.auftrag == auftrag, geraete[ObjectIdentifier(g.anzeige)] === g else { return }
            g.geschrieben = true
            g.anzeige.rufe(Huelle.puls(dunkel: dunkel()))
            zeige(g)
        }
    }

    private func zeige(_ g: Geraet) {
        guard let z = g.programm?.zustand else { return }
        g.anzeige.rufe("window.show&&window.show(JSON.parse(\(jsText(z))))")
    }

    private func pulse() {
        warDunkel = dunkel()
        for g in geraete.values where g.geschrieben { g.anzeige.rufe(Huelle.puls(dunkel: warDunkel)) }
    }

    private func takte(_ sekunden: Int, _ tue: @escaping () -> Void) {
        let u = DispatchSource.makeTimerSource(queue: .main)
        u.schedule(deadline: .now() + .seconds(sekunden), repeating: .seconds(sekunden))
        u.setEventHandler(handler: tue)
        u.resume()
        uhren.append(u)
    }
}
