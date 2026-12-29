import Foundation
import Naht
import Testing
@testable import Anschluss

private final class Schirm: Anzeige {
    let kennung: String
    init(_ kennung: String = "eins") { self.kennung = kennung }
    var protokoll: [String] = []
    var offen: ((Bool) -> Void)?
    func schreibe(_ html: String, fertig: @escaping (Bool) -> Void) { protokoll.append("seite:" + html); offen = fertig }
    func rufe(_ js: String) { protokoll.append(js) }
    func fertig(_ ok: Bool = true) { let f = offen; offen = nil; f?(ok) }
}

private final class Quelle: Geraetequelle {
    var bereit: ((Anzeige) -> Void)?, weg: ((Anzeige) -> Void)?, gemeldet: ((Anzeige, String) -> Void)?, lagen: (([(name: String, lage: Lage)]) -> Void)?
    func start() {}
}

/// Programm am echten Socket. Gelesen wird in einem eigenen Thread, damit die Hauptwarteschlange frei bleibt.
private final class Klient: @unchecked Sendable {
    private let fd: Int32
    private let schloss = NSLock()
    private var da: [String] = []
    var erhalten: [String] { schloss.withLock { da } }
    init(_ pfad: String) throws {
        fd = try #require(Sockel.verbinde(pfad))
        Thread.detachNewThread { [self] in
            while let n = Sockel.nachricht(fd) { schloss.withLock { da.append(String(decoding: n.roh, as: UTF8.self)) } }
        }
    }
    func sende(_ n: [String: Any]) { _ = Sockel.sende(fd, try! JSONSerialization.data(withJSONObject: n)) }
    func seite(_ html: String) { sende(["type": "page", "html": html]) }
    func zustand(_ z: Any) { sende(["type": "state", "state": z]) }
    func ende() { shutdown(fd, SHUT_RDWR) }
    /// Nur die Länge einer zu großen Nachricht; die Gegenstelle legt dabei auf.
    func zuGross() { var n = UInt32(Sockel.hoechstens + 1).bigEndian; _ = write(fd, &n, 4) }
}

@MainActor private func warte(_ bis: () -> Bool, sekunden: Double = 3, _ ort: SourceLocation = #_sourceLocation) async throws {
    let schluss = Date().addingTimeInterval(sekunden)
    while !bis() {
        try #require(Date() < schluss, "Zeit abgelaufen", sourceLocation: ort)
        try await Task.sleep(for: .milliseconds(5))
    }
}

/// Im Temp-Ordner des Nutzers: Den räumt macOS selbst auf, und der Pfad ist kurz genug.
private func neuerPfad() -> String { FileManager.default.temporaryDirectory.appendingPathComponent("ia-\(UUID().uuidString.prefix(8))/a").path }
private func stand(_ json: String) -> String { "window.show&&window.show(JSON.parse(\(jsText(json))))" }
private let hell = Huelle.puls(dunkel: false)

@MainActor private struct Aufbau {
    let quelle = Quelle(), pfad = neuerPfad(), anschluss: Anschluss
    init(dunkel: @escaping () -> Bool = { false }) throws {
        anschluss = Anschluss(quelle: quelle, pfad: pfad, dunkel: dunkel)
        try anschluss.start()
    }
    func programm() async throws -> Klient {
        let k = try Klient(pfad)
        try await warte { !k.erhalten.isEmpty }
        return k
    }
    /// Gerät, dessen erstes Schreiben schon abgeschlossen ist.
    func geraet(_ kennung: String = "eins") -> Schirm { let s = Schirm(kennung); quelle.bereit?(s); s.fertig(); return s }
}

@Suite @MainActor struct AnschlussTests {
    @Test func begruessungUndRechte() async throws {
        let a = try Aufbau()
        let k = try await a.programm()
        #expect(k.erhalten == [#"{"type":"hello","app":"sesscue-connector","format":1}"#])
        let ordner = (a.pfad as NSString).deletingLastPathComponent
        #expect(try FileManager.default.attributesOfItem(atPath: ordner)[.posixPermissions] as? Int == 0o700)
    }

    @Test func seiteVorZustandAuchBeiSpaetemFertig() async throws {
        let a = try Aufbau()
        let s = Schirm()
        a.quelle.bereit?(s)
        #expect(s.protokoll == ["seite:" + Huelle.leer])
        s.fertig()
        let k = try await a.programm()
        k.seite("A"); k.zustand(1)
        try await warte { s.protokoll.contains("seite:A") }
        k.zustand(2)
        try await Task.sleep(for: .milliseconds(50))
        #expect(s.protokoll.last == "seite:A")
        s.fertig(false)
        #expect(Array(s.protokoll.suffix(3)) == ["seite:A", hell, stand("2")])
        k.zustand(["x": "a\u{2028}b"])
        try await warte { s.protokoll.last == stand("{\"x\":\"a\u{2028}b\"}") }
    }

    @Test func spaeteresGeraetUndKeinWarten() async throws {
        let a = try Aufbau()
        let traege = Schirm()
        a.quelle.bereit?(traege)            // meldet nie fertig
        let k = try await a.programm()
        k.seite("A"); k.zustand(7)
        try await warte { traege.protokoll.contains("seite:A") }
        try await Task.sleep(for: .milliseconds(50))
        let s = a.geraet()
        #expect(s.protokoll == ["seite:A", hell, stand("7")])
        k.zustand(8)
        try await warte { s.protokoll.last == stand("8") }
        #expect(traege.protokoll == ["seite:" + Huelle.leer, "seite:A"])
        a.quelle.weg?(s)
        k.zustand(9)
        try await Task.sleep(for: .milliseconds(50))
        #expect(s.protokoll.last == stand("8"))
    }

    @Test func wechselRueckkehrUndTipp() async throws {
        let a = try Aufbau()
        let s = a.geraet()
        let eins = try await a.programm()
        eins.seite("A"); eins.zustand(1)
        try await warte { s.protokoll.contains("seite:A") }
        s.fertig()

        let leer = try await a.programm()            // ohne Seite: verdrängt nichts
        leer.zustand(99)
        try await Task.sleep(for: .milliseconds(50))
        #expect(s.protokoll.last != stand("99"))
        #expect(s.protokoll.filter { $0.hasPrefix("seite:") }.count == 2)

        let zwei = try await a.programm()
        zwei.seite("B")
        try await warte { s.protokoll.last == "seite:B" }
        s.fertig()
        eins.zustand(2)                              // wird nur gemerkt
        try await Task.sleep(for: .milliseconds(50))
        a.quelle.gemeldet?(s, "kaputt")
        a.quelle.gemeldet?(s, "[1]")
        a.quelle.gemeldet?(s, #"{"art":"tipp","id":"x"}"#)
        try await warte { zwei.erhalten.count == 2 }
        #expect(zwei.erhalten.last == #"{"art":"tipp","id":"x"}"#)
        #expect(eins.erhalten.count == 1)

        zwei.ende()
        try await warte { s.protokoll.last == "seite:A" }
        s.fertig()
        #expect(s.protokoll.last == stand("2"))
        eins.ende()
        try await warte { s.protokoll.last == "seite:" + Huelle.leer }
    }

    @Test func wischenJeGeraet() async throws {
        let a = try Aufbau()
        let pad = a.geraet("pad"), phone = a.geraet("phone")
        func fertig() { pad.fertig(); phone.fertig() }
        var alle: [Klient] = []
        for name in ["A", "B", "C"] {
            let k = try await a.programm(); alle.append(k)
            k.zustand(name); k.seite(name)
            try await warte { pad.protokoll.last == "seite:" + name && phone.protokoll.last == "seite:" + name }
            fertig()
        }
        func wisch(_ s: Schirm, _ wohin: String) { a.quelle.gemeldet?(s, "{\"connector\":\"\(wohin)\"}"); s.fertig() }

        // Nach dem letzten kommt das erste, und nur dieses Gerät wechselt
        wisch(pad, "next")
        #expect(Array(pad.protokoll.suffix(3)) == ["seite:A", hell, stand("\"A\"")])
        #expect(phone.protokoll.last == stand("\"C\""))
        wisch(phone, "previous")
        #expect(phone.protokoll.last == stand("\"B\""))

        // Zustand und Meldungen gehören zu dem, was auf dem Gerät steht
        alle[0].zustand(1)
        try await warte { pad.protokoll.last == stand("1") }
        #expect(phone.protokoll.last == stand("\"B\""))
        a.quelle.gemeldet?(pad, #"{"t":1}"#); a.quelle.gemeldet?(phone, #"{"t":2}"#)
        try await warte { alle[0].erhalten.count == 2 && alle[1].erhalten.count == 2 }
        #expect(alle.map { $0.erhalten.dropFirst().joined() } == [#"{"t":1}"#, #"{"t":2}"#, ""])

        // Ein weiteres Programm verdrängt keine Wahl, auch nicht nach dem Abstecken
        let d = try await a.programm()
        d.seite("D")
        let neu = a.geraet("neu")
        try await warte { neu.protokoll.last == "seite:D" || neu.protokoll.contains("seite:D") }
        a.quelle.weg?(pad)
        #expect(a.geraet("pad").protokoll.first == "seite:A")
        #expect(phone.protokoll.last == stand("\"B\""))

        // Endet das gewählte, kommt das jüngste; startet es neu, ist es dort wieder zu sehen
        alle[1].ende()
        try await warte { phone.protokoll.last == "seite:D" }
        phone.fertig()
        let b = try await a.programm()
        b.seite("B2")
        try await warte { phone.protokoll.last == "seite:B2" }
    }

    @Test func wischenMitEinemProgramm() async throws {
        let a = try Aufbau()
        let s = a.geraet(), k = try await a.programm()
        a.quelle.gemeldet?(s, #"{"connector":"next"}"#)
        k.seite("A")
        try await warte { s.protokoll.last == "seite:A" }
        s.fertig()
        let vorher = s.protokoll
        a.quelle.gemeldet?(s, #"{"connector":"next"}"#)
        #expect(s.protokoll == vorher)
        try await Task.sleep(for: .milliseconds(50))
        #expect(k.erhalten.count == 1)
    }

    @Test func unlesbaresSchliesstDieVerbindung() async throws {
        let a = try Aufbau()
        let s = a.geraet()
        let k = try await a.programm()
        k.seite("A")
        try await warte { s.protokoll.last == "seite:A" }
        k.zuGross()
        try await warte { s.protokoll.last == "seite:" + Huelle.leer }
    }

    @Test func pfadRegeln() throws {
        let lang = Anschluss(quelle: Quelle(), pfad: "/tmp/" + String(repeating: "x", count: 120), dunkel: { false })
        #expect(throws: (any Error).self) { try lang.start() }

        let a = try Aufbau()
        let zweiter = Anschluss(quelle: Quelle(), pfad: a.pfad, dunkel: { false })
        #expect(throws: LaeuftSchon.self) { try zweiter.start() }

        // Verwaiste Socket-Datei: gebunden, aber niemand lauscht mehr.
        let pfad = neuerPfad()
        try FileManager.default.createDirectory(atPath: (pfad as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        let alt = Sockel.neu()
        #expect(Sockel.mit(try Sockel.adresse(pfad), { bind(alt, $0, $1) }) == 0)
        close(alt)
        try Anschluss(quelle: Quelle(), pfad: pfad, dunkel: { false }).start()
    }

    @Test func dunkelWechseltDenPuls() async throws {
        var dunkel = false
        let a = try Aufbau(dunkel: { dunkel })
        let s = a.geraet()
        #expect(s.protokoll.last == hell)
        dunkel = true
        try await warte({ s.protokoll.last == Huelle.puls(dunkel: true) }, sekunden: 4)
    }
}
