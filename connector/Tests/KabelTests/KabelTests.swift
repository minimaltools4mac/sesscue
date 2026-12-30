import Foundation
import JavaScriptCore
import Testing
@testable import Kabel

private func binaer(_ o: [String: Any]) -> Data { alsPlist(o, .binary) }
private func json(_ o: [String: Any]) -> Data { try! JSONSerialization.data(withJSONObject: o) }

@Test func rahmenBeiHalberLieferung() throws {
    let ganz = Zerleger.rahmen(Data("Hallo".utf8))
    var z = Zerleger()
    for i in 0..<ganz.count - 1 { #expect(try z.nimm(ganz.subdata(in: i..<i + 1)).isEmpty) }
    #expect(try z.nimm(ganz.suffix(1)) == [Data("Hallo".utf8)])
}

@Test func mehrereRahmenAufEinmal() throws {
    let a = Zerleger.rahmen(Data("eins".utf8)), b = Zerleger.rahmen(Data("zwei".utf8)), c = Zerleger.rahmen(Data("drei".utf8))
    var z = Zerleger()
    #expect(try z.nimm(a + b + c.prefix(6)) == [Data("eins".utf8), Data("zwei".utf8)])
    #expect(try z.nimm(c.dropFirst(6)) == [Data("drei".utf8)])
}

@Test(arguments: [true, false]) func verpackenHinUndZurueck(alt: Bool) throws {
    var i = Inspektor(alt: alt)
    let n = try i.nimm(i.verpacke("_rpc_probe:", ["Wert": 7]))
    #expect(n.map(\.art) == ["_rpc_probe:"])
    #expect(n.first?.inhalt["Wert"] as? Int == 7)
    #expect(n.first?.inhalt["WIRConnectionIdentifierKey"] is String)
}

@Test func alteVerpackungInTeilen() throws {
    var i = Inspektor(alt: true)
    let innen = binaer(["__selector": "_rpc_probe:", "__argument": ["Wert": String(repeating: "x", count: 500)]])
    #expect(try i.nimm(Zerleger.rahmen(binaer(["WIRPartialMessageKey": innen.prefix(200)]))).isEmpty)
    #expect(try i.nimm(Zerleger.rahmen(binaer(["WIRPartialMessageKey": innen.subdata(in: 200..<400)]))).isEmpty)
    #expect(try (i.nimm(Zerleger.rahmen(binaer(["WIRFinalMessageKey": innen.dropFirst(400)]))).first?.inhalt["Wert"] as? String)?.count == 500)
    #expect(try i.nimm(i.verpacke("_rpc_danach:")).first?.art == "_rpc_danach:")       // nichts vom ersten Mal übrig
}

/// So meldet das Gerät seine Programme: Safari, sein Seitenprozess, das Symbol und ein fremdes Programm mit eigenem Seitenprozess.
private func programme(_ ziel: String) -> (Programme, listen: Set<String>) {
    var p = Programme()
    let l = p.merke(Nachricht(art: "_rpc_reportConnectedApplicationList:", inhalt: ["WIRApplicationDictionaryKey": [
        "PID:1": ["WIRApplicationBundleIdentifierKey": Programme.safari],
        "PID:2": ["WIRApplicationBundleIdentifierKey": "com.apple.WebKit.WebContent", "WIRHostApplicationIdentifierKey": "PID:1"],
        "PID:3": ["WIRApplicationBundleIdentifierKey": Programme.symbol],
        "PID:4": ["WIRApplicationBundleIdentifierKey": "com.example.fremd"],
        "PID:5": ["WIRApplicationBundleIdentifierKey": "com.apple.WebKit.WebContent", "WIRHostApplicationIdentifierKey": "PID:4"]]]), zu: ziel)
    return (p, Set(l))
}
private func liste(_ adressen: String...) -> [String: Any] {
    Dictionary(uniqueKeysWithValues: adressen.enumerated().map { ("\($0.offset + 1)", ["WIRPageIdentifierKey": $0.offset + 1, "WIRURLKey": $0.element] as [String: Any]) })
}

@Test func zielInSafari() {
    let (p, listen) = programme(Programme.safari)
    #expect(listen == ["PID:1", "PID:2"])
    #expect(p.ziele("PID:2", liste("https://example.com", eigene, "about:blank"), alt: false) == [2])
    #expect(p.ziele("PID:2", liste("https://example.com", "about:blank", "data:,andere", "data:text/html,x", ""), alt: false).isEmpty)
    #expect(p.ziele("PID:5", liste(eigene), alt: false).isEmpty)
    #expect(p.ziele("PID:3", liste(eigene), alt: false).isEmpty)
}

@Test func zielAmSymbol() {
    let (p, listen) = programme(Programme.symbol)
    #expect(listen == ["PID:3"])
    #expect(p.ziele("PID:3", liste("data:text/html;charset=utf-8;base64,eA=="), alt: true) == [1])
    #expect(p.ziele("PID:3", liste("https://example.com", "about:blank"), alt: true).isEmpty)
    #expect(p.ziele("PID:2", liste("data:text/html,x"), alt: true).isEmpty)
    #expect(p.leere("PID:2", liste("https://example.com", "about:blank")) == [2])      // fürs Startsymbol
}

@Test func seitenprozessVorSafariGemeldet() {
    var p = Programme()
    #expect(p.merke(Nachricht(art: "_rpc_applicationConnected:", inhalt: ["WIRApplicationIdentifierKey": "PID:2", "WIRApplicationBundleIdentifierKey": "com.apple.WebKit.WebContent", "WIRHostApplicationIdentifierKey": "PID:1"]), zu: Programme.safari).isEmpty)
    #expect(Set(p.merke(Nachricht(art: "_rpc_applicationConnected:", inhalt: ["WIRApplicationIdentifierKey": "PID:1", "WIRApplicationBundleIdentifierKey": Programme.safari]), zu: Programme.safari)) == ["PID:1", "PID:2"])
}

@Test func zielImVollbild() {
    var p = Programme()
    _ = p.merke(Nachricht(art: "_rpc_reportConnectedApplicationList:", inhalt: ["WIRApplicationDictionaryKey": [
        "PID:1": ["WIRApplicationBundleIdentifierKey": Programme.safari, "WIRIsApplicationActiveKey": 1],
        "PID:4": ["WIRApplicationBundleIdentifierKey": "com.example.fremd", "WIRIsApplicationActiveKey": 2],
        "PID:6": ["WIRApplicationBundleIdentifierKey": Programme.vollbild, "WIRIsApplicationActiveKey": 2],
        "PID:7": ["WIRApplicationBundleIdentifierKey": "com.apple.WebKit.WebContent", "WIRHostApplicationIdentifierKey": "PID:6"]]]), zu: Programme.vollbild)
    #expect(p.ziele("PID:6", liste(eigene), alt: false) == [1])
    #expect(p.ziele("PID:7", liste(eigene), alt: false) == [1])
    #expect(p.ziele("PID:6", liste("https://example.com", "about:blank", "data:,andere", "data:text/html,x"), alt: false).isEmpty)
    #expect(p.ziele("PID:4", liste(eigene), alt: false).isEmpty)                    // unsere Adresse in einem dritten Programm
    #expect(p.ziele("PID:6", liste("data:text/html,x"), alt: true).isEmpty)          // der alte Weg kennt das Vollbild-Programm nicht
    #expect(p.istVorn("PID:6")); #expect(p.istVorn("PID:7")); #expect(!p.istVorn("PID:1")); #expect(!p.istVorn("PID:9"))
}

@Test func vornGewinnt() {
    func u(_ selbes: Bool, juenger: Bool = false, wartet: Bool = false, neu: Bool = false, bisher: Bool = false) -> Bool {
        Geraet.uebernimmt(selbesProgramm: selbes, juenger: juenger, wartetLange: wartet, neuesVorn: neu, bisherigesVorn: bisher)
    }
    #expect(u(false, neu: true)); #expect(!u(false, neu: true, bisher: true)); #expect(!u(false)); #expect(!u(false, bisher: true))
    #expect(u(false, wartet: true)); #expect(u(false, wartet: true, neu: true, bisher: true))   // wie bisher: Eine Seite, die lange nur wartet, darf abgelöst werden,
    #expect(!u(false, wartet: true, bisher: true))                                  // nur nicht aus dem Hintergrund, solange ihr Programm vorn ist
    #expect(u(true, juenger: true)); #expect(!u(true, wartet: true, neu: true))     // im selben Programm zählt nur die jüngere Seite
}

@Test func sprechweiseJeVersion() {
    func w(_ version: String) -> [Bool]? { Geraet.sprechweise(version).map { [$0.alt, $0.erprobt] } }
    #expect(w("9.3.6") == [true, true]); #expect(w("10.3.3") == [true, false])                 // alter Weg
    #expect(w("11.4") == [false, false]); #expect(w("12.5.7") == [false, false]); #expect(w("18.2") == [false, false])
    #expect(w("16.1.2") == [false, true]); #expect(w("17.7.12") == [false, true]); #expect(w("26.7.5") == [false, true])
    #expect(w("?") == nil); #expect(w("") == nil)                                               // nicht lesbar: nichts versuchen
}

@Test func profilOeffnetUnsereSeiteImVollbild() throws {
    let clips = try #require(plist(Profil.daten(bild: Data([1, 2, 3])))["PayloadContent"] as? [[String: Any]])
    #expect(clips.count == 1)
    #expect(clips.first?["URL"] as? String == Seite.adresse)
    #expect(clips.first?["Icon"] as? Data == Data([1, 2, 3]))
    #expect(clips.first?["FullScreen"] as? Bool == true)
}

@Test func skripteTrennen() {
    let (html, skripte) = trenneSkripte("<body><script>var a='$1';</script><p>Text</p>\n<SCRIPT type=\"text/javascript\">\nb();\n</SCRIPT></body>")
    #expect(html == "<body><p>Text</p>\n</body>")
    #expect(skripte == ["var a='$1';", "\nb();\n"])
}

@Test func nurDieGeschriebeneSeiteMeldet() {
    var s = Seite(programm: "PID:2", nummer: 1)
    #expect(s.meldet("ANZEIGE:1") == nil)
    s.stand = .bereit
    #expect(s.meldet("ANZEIGE:1") == nil)
    s.stand = .geschrieben
    #expect(s.meldet("ANZEIGE:2") == "2")
    #expect(s.meldet() == "2")                                                  // dieselbe Zeile noch einmal
    #expect(s.meldet("andere Zeile") == nil)
    #expect(s.meldet() == nil)
    #expect(s.meldet("ANZEIGE:3") == "3")
    s.stand = .wartet
    #expect(s.meldet() == nil)
}

private let eigene = "data:,sesscue"

@Test func nurUnsereAdresse() {
    /// `fremd`: was eine Webseite in einem selbst geöffneten Fenster vorher überschreiben kann.
    func gilt(_ alt: Bool, _ adresse: String, fremd: String = "") -> Bool? {
        JSContext()!.evaluateScript("var location={href:'\(adresse)'};" + fremd + Seite.istUnsere(alt: alt))?.toBool()
    }
    #expect(gilt(false, eigene) == true)
    for a in ["about:blank", "about:blank#sesscue", "data:,sesscue#x", "data:text/html,sesscue", "https://example.com/data:,sesscue"] {
        #expect(gilt(false, a) == false)
        #expect(gilt(false, a, fremd: "var window={opener:null},self={origin:'null'};RegExp.prototype.test=function(){return true};String.prototype.indexOf=function(){return 0};") == false)
    }
    #expect(gilt(true, "data:text/html;charset=utf-8;base64,eA==") == true)
    #expect(gilt(true, "https://example.com/data:text/html") == false)
}

@Test func zuGrossesWirdAbgelehnt() {
    var z = Zerleger()
    #expect(throws: (any Error).self) { try z.nimm(Data([0xFF, 0xFF, 0xFF, 0xFF, 0])) }
    #expect(throws: (any Error).self) { try Usbmuxd.rohr(1, port: 70_000) }
}

@Test func erstPruefenDannAusfuehren() {
    func wert(_ js: String, adresse: String = eigene, huelle: Bool = false, alt: Bool = false) -> String? {
        let c = JSContext()!
        c.evaluateScript("var lief=false,location={href:'\(adresse)'},window={};")
        let w = c.evaluateScript(Seite.geprueft(js, alt: alt, mitHuelle: huelle))
        return (w?.isString == true ? w!.toString()! : "ohne Wert") + (c.evaluateScript("lief").toBool() ? ", lief" : "")
    }
    #expect(wert("lief=true // Schluss") == "gut, lief")
    #expect(wert("lief=true;gibtsNicht()") == "fehler, lief")
    #expect(wert("lief=true;)") == "ohne Wert")
    #expect(wert("lief=true", adresse: "https://example.com") == "fremd")
    #expect(wert("lief=true", huelle: true) == "fehlt")
    #expect(wert("lief=true", adresse: "data:text/html;base64,eA==", alt: true) == "gut, lief")
    #expect(wert("lief=true", adresse: "https://example.com", alt: true) == "fremd")
    #expect(wert("lief=true", adresse: "https://example.com", huelle: true) == "fremd")
}

@Test func innereAntwortZaehlt() {
    let innen = #"{"id":5,"result":{"result":{"type":"string","value":"gut"},"wasThrown":false}}"#
    #expect(Meldung(json(["method": "Target.dispatchMessageFromTarget", "params": ["targetId": "page-1", "message": innen]]), alt: false) == .antwort(5, wert: "gut", gescheitert: false))
    #expect(Meldung(json(["id": 5, "result": [String: Any]()]), alt: false) == nil)        // äußere Bestätigung
    #expect(Meldung(Data(innen.utf8), alt: true) == .antwort(5, wert: "gut", gescheitert: false))
    #expect(Meldung(Data(#"{"id":6,"result":{"result":{"type":"object","description":"SyntaxError"},"wasThrown":true}}"#.utf8), alt: true) == .antwort(6, wert: nil, gescheitert: true))
}

@Test func zielwechsel() {
    #expect(Meldung(json(["method": "Target.targetCreated", "params": ["targetInfo": ["targetId": "page-1", "type": "page"]]]), alt: false) == .ziel("page-1"))
    #expect(Meldung(json(["method": "Target.targetCreated", "params": ["targetInfo": ["targetId": "worker-1", "type": "worker"]]]), alt: false) == nil)
    #expect(Meldung(json(["method": "Target.didCommitProvisionalTarget", "params": ["oldTargetId": "page-1", "newTargetId": "page-2"]]), alt: false) == .ziel("page-2"))
}
