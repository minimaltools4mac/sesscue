import Foundation
import Naht

/// Nachrichten mit 4 Byte Länge davor (big endian), wie lockdown und der Web-Inspektor sie schicken.
struct Zerleger {
    private static let hoechstens = 1 << 24         // mehr schickt kein echtes Gerät
    private var puffer = Data()

    static func rahmen(_ d: Data) -> Data { withUnsafeBytes(of: UInt32(d.count).bigEndian) { Data($0) } + d }

    /// Nimmt Geliefertes an und gibt heraus, was vollständig ist; Halbes bleibt liegen.
    mutating func nimm(_ d: Data) throws -> [Data] {
        puffer += d
        var fertig = [Data](), da = 0
        while puffer.count - da >= 4 {
            let n = Int(puffer.withUnsafeBytes { UInt32(bigEndian: $0.loadUnaligned(fromByteOffset: da, as: UInt32.self)) })
            guard n <= Self.hoechstens else { throw Fehler.aufgelegt }
            guard puffer.count - da >= 4 + n else { break }
            fertig.append(puffer.subdata(in: da + 4 ..< da + 4 + n)); da += 4 + n
        }
        if da > 0 { puffer = puffer.subdata(in: da ..< puffer.count) }
        return fertig
    }
}

struct Nachricht { let art: String, inhalt: [String: Any] }

/// Die beiden Sprechweisen des Web-Inspektors. `alt` (bis iOS 10, erprobt mit 9): Jede Nachricht steckt, auch in Teilen, in einem Umschlag. Neuer (ab iOS 11, erprobt mit 16, 17 und 26): ohne Umschlag.
struct Inspektor {
    let alt: Bool
    private let kennung = UUID().uuidString
    private var zerleger = Zerleger(), teile = Data()

    init(alt: Bool) { self.alt = alt }

    func verpacke(_ art: String, _ inhalt: [String: Any] = [:]) -> Data {
        var p = alsPlist(["__selector": art, "__argument": inhalt.merging(["WIRConnectionIdentifierKey": kennung]) { a, _ in a }], .binary)
        if alt { p = alsPlist(["WIRFinalMessageKey": p], .binary) }
        return Zerleger.rahmen(p)
    }

    mutating func nimm(_ d: Data) throws -> [Nachricht] {
        var fertig = [Nachricht]()
        for roh in try zerleger.nimm(d) {
            var p = plist(roh)
            if let t = p["WIRPartialMessageKey"] as? Data { teile += t; if teile.count > 1 << 24 { throw Fehler.aufgelegt }; continue }
            if let t = p["WIRFinalMessageKey"] as? Data { p = plist(teile + t); teile = Data() }
            if let art = p["__selector"] as? String { fertig.append(Nachricht(art: art, inhalt: p["__argument"] as? [String: Any] ?? [:])) }
        }
        return fertig
    }
}

/// Programme auf dem Gerät, die Seiten zeigen können.
struct Programme {
    /// `vollbild`: Dort läuft auf dem neuen Weg die Seite des Startsymbols (gemessen mit iOS 16, 17 und 26). Dasselbe Programm zeigt auch die Browser-Fenster anderer Apps;
    /// geschrieben wird deshalb wie in Safari nur in die Seite mit genau unserer Adresse.
    static let safari = "com.apple.mobilesafari", symbol = "com.apple.webapp", vollbild = "com.apple.SafariViewService"
    private var bekannt: [String: (name: String, wirt: String?, vorn: Bool)] = [:]

    /// Merkt sich neue und geänderte Programme und nennt, wessen Seitenliste für `ziel` jetzt zu holen ist.
    mutating func merke(_ n: Nachricht, zu ziel: String) -> [String] {
        var neu = n.inhalt["WIRApplicationDictionaryKey"] as? [String: [String: Any]] ?? [:]
        if ["_rpc_applicationConnected:", "_rpc_applicationUpdated:"].contains(n.art), let k = n.inhalt["WIRApplicationIdentifierKey"] as? String { neu[k] = n.inhalt }
        for (k, p) in neu { bekannt[k] = (p["WIRApplicationBundleIdentifierKey"] as? String ?? "", p["WIRHostApplicationIdentifierKey"] as? String, p["WIRIsApplicationActiveKey"] as? Int == 2) }
        return alle(ziel).filter { neu[$0] != nil || neu[bekannt[$0]?.wirt ?? ""] != nil }
    }
    mutating func entferne(_ k: String) { bekannt[k] = nil }

    /// Das Programm selbst oder ein Seitenprozess, der für es arbeitet.
    func gehoert(_ k: String, zu ziel: String) -> Bool {
        guard let p = bekannt[k] else { return false }
        return p.name == ziel || p.wirt.flatMap { bekannt[$0]?.name } == ziel
    }
    func alle(_ ziel: String) -> [String] { bekannt.keys.filter { gehoert($0, zu: ziel) } }
    /// Ist das Programm (oder das, für das es arbeitet) auf dem Gerät gerade vorn? Das Gerät meldet 2 für vorn, 1 für eben verlassen, 0 für den Hintergrund.
    func istVorn(_ k: String) -> Bool { bekannt[k].map { $0.vorn || $0.wirt.flatMap { bekannt[$0]?.vorn } == true } == true }

    /// Seiten des Programms `k`, in die geschrieben werden darf: bei „alt“ die Symbol-Seite, sonst nur Seiten in Safari oder im Vollbild-Programm mit genau dieser Adresse.
    func ziele(_ k: String, _ liste: [String: Any], alt: Bool) -> [Int] {
        guard alt ? gehoert(k, zu: Self.symbol) : gehoert(k, zu: Self.safari) || gehoert(k, zu: Self.vollbild) else { return [] }
        return Self.seiten(liste) { alt ? $0.hasPrefix("data:text/html") : $0 == Seite.adresse }
    }
    /// Leere Seiten in Safari. Nur für die Startseite mit den vier Schritten (alter Weg), dort steht nichts Vertrauliches.
    func leere(_ k: String, _ liste: [String: Any]) -> [Int] { gehoert(k, zu: Self.safari) ? Self.seiten(liste) { $0 == "about:blank" || $0.hasPrefix("about:blank#") } : [] }

    private static func seiten(_ liste: [String: Any], _ passt: (String) -> Bool) -> [Int] {
        liste.values.compactMap { $0 as? [String: Any] }.filter { passt($0["WIRURLKey"] as? String ?? "") }.compactMap { $0["WIRPageIdentifierKey"] as? Int }.sorted()
    }
}

/// Eine Seite auf dem Gerät und der Absender, unter dem wir mit ihr sprechen.
struct Seite {
    enum Stand { case wartet, bereit, geschrieben }
    /// Öffnet auf dem neuen Weg das Startsymbol im Vollbild; der Nutzer kann sie auch selbst in Safari eintippen.
    static let adresse = "data:,sesscue"
    let programm: String, nummer: Int, absender = UUID().uuidString, seit = zeit()
    var ziel: String?, stand = Stand.wartet
    private var letzteZeile = ""

    init(programm: String, nummer: Int) { self.programm = programm; self.nummer = nummer }

    /// Was eine Konsolenzeile meldet; nil bei fremden Zeilen und solange dort nicht steht, was wir geschrieben haben. Ohne Zeile: dieselbe wie eben.
    mutating func meldet(_ zeile: String? = nil) -> String? {
        if let zeile { letzteZeile = zeile }
        return stand == .geschrieben && letzteZeile.hasPrefix(Huelle.vorsatz) ? String(letzteZeile.dropFirst(Huelle.vorsatz.count)) : nil
    }

    /// JavaScript-Bedingung vor jedem Schreiben und Rufen: Steht dort noch die Seite, in die wir schreiben dürfen?
    /// Am 29.12.2026 in WebKit nachgestellt: Eine leere Seite (about:blank) erbt die Herkunft der Webseite, die ihren Tab geöffnet hat; die könnte mitlesen.
    /// Eine `data:`-Seite hat immer eine eigene Herkunft: Darauf ruht der Schutz. Neuere Systeme lassen zudem keine Webseite einen Tab dorthin schicken;
    /// bei älteren (vor 2020) ist das nicht gesichert. `location` lässt sich nicht überschreiben,
    /// jede Funktion schon: deshalb auf dem neuen Weg nur `===`.
    static func istUnsere(alt: Bool) -> String { alt ? "(location.href.indexOf('data:text/html')===0)" : "(location.href===\(jsText(adresse)))" }

    /// Prüft und führt erst dann `js` aus. Liefert „fremd“, „fehlt“ (unsere Hülle ist weg), „fehler“ (js ist gescheitert) oder „gut“.
    /// Gar kein Wert heißt: `js` ist kein gültiges JavaScript und lief nicht, oder die Prüfung selbst ist gescheitert.
    static func geprueft(_ js: String, alt: Bool, mitHuelle: Bool = false) -> String {
        "!\(istUnsere(alt: alt))?'fremd':\(mitHuelle ? "!window.__anzeige?'fehlt':" : "")(function(){try{(function(){\(js)\n})();return 'gut'}catch(e){return 'fehler'}})()"
    }
}

/// Was eine Seite über den Inspektor sagt; alles andere ist nil.
enum Meldung: Equatable {
    case ziel(String)                                       // nur „neu“: wohin Befehle gehen
    case antwort(Int, wert: String?, gescheitert: Bool)
    case konsole(String)
    case nochmal                                            // dieselbe Konsolenzeile wie eben (der neue Weg zählt nur hoch)

    init?(_ daten: Data, alt: Bool) {
        guard var j = Self.json(daten) else { return nil }
        if !alt {
            let p = j["params"] as? [String: Any]
            switch j["method"] as? String {
            case "Target.targetCreated":
                guard let i = p?["targetInfo"] as? [String: Any], i["type"] as? String == "page", i["isProvisional"] as? Bool != true, let z = i["targetId"] as? String else { return nil }
                self = .ziel(z); return
            case "Target.didCommitProvisionalTarget":
                guard let z = p?["newTargetId"] as? String else { return nil }
                self = .ziel(z); return
            case "Target.dispatchMessageFromTarget":
                guard let innen = (p?["message"] as? String).flatMap({ Self.json(Data($0.utf8)) }) else { return nil }
                j = innen
            default: return nil                             // auch die äußere Bestätigung: Sie sagt nichts über die Seite
            }
        }
        if let nr = j["id"] as? Int {
            let r = j["result"] as? [String: Any]
            self = .antwort(nr, wert: (r?["result"] as? [String: Any])?["value"] as? String, gescheitert: r == nil || r?["wasThrown"] as? Bool == true)
        } else if j["method"] as? String == "Console.messageAdded", let t = ((j["params"] as? [String: Any])?["message"] as? [String: Any])?["text"] as? String {
            self = .konsole(t)
        } else if j["method"] as? String == "Console.messageRepeatCountUpdated" { self = .nochmal } else { return nil }
    }
    private static func json(_ d: Data) -> [String: Any]? { (try? JSONSerialization.jsonObject(with: d)) as? [String: Any] }
}

/// Trennt die Skripte vom HTML: Eingebettet sperrt sie manche leere Seite, einzeln ausgeführt laufen sie.
func trenneSkripte(_ html: String) -> (html: String, skripte: [String]) {
    let muster = try! NSRegularExpression(pattern: "<script[^>]*>(.*?)</script\\s*>", options: [.caseInsensitive, .dotMatchesLineSeparators])
    let alles = NSRange(html.startIndex..., in: html)
    return (muster.stringByReplacingMatches(in: html, range: alles, withTemplate: ""), muster.matches(in: html, range: alles).map { String(html[Range($0.range(at: 1), in: html)!]) })
}
