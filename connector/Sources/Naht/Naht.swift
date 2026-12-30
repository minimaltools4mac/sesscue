import Foundation

/// Was der Nutzer als Nächstes tun muss, je Gerät. Die Sätze dazu stehen im Menü.
public enum Lage: Equatable, Sendable {
    case verbindet
    case vertrautNicht              // keine Kopplung mit diesem Mac
    case schalterAus                // „Webinformationen“ / „Web-Inspektor“ ist aus
    case nichtErprobt(String)       // Systemversion nicht lesbar: Dann wird nichts versucht
    case wartetAufSymbol            // alter Weg (bis iOS 10): Symbol „SessCue“ antippen
    case wartetAufSeite             // neuer Weg (ab iOS 11): Symbol „SessCue“ antippen oder die Adresse aus dem Menü in Safari öffnen
    case zeigt
}

/// Ein Gerät, dessen Seite gerade erreichbar ist.
public protocol Anzeige: AnyObject {
    /// Bleibt beim Abstecken und Wiederkommen gleich.
    var kennung: String { get }
    /// Schreibt die Seite: HTML ohne Skripte, dann `Huelle.skript`, dann jedes Skript der Seite in einer eigenen Funktion.
    /// Ein neues `schreibe` löst ein laufendes ab (dessen `fertig` entfällt). Falsch: Ein Skript der Seite ist gescheitert; niemand wiederholt.
    /// Antwortet die Seite gar nicht, entfällt `fertig` ebenfalls: Dann kommt `weg` und, sobald sie wieder antwortet, `bereit`.
    func schreibe(_ html: String, fertig: @escaping (Bool) -> Void)
    /// Führt etwas auf der geschriebenen Seite aus. Fehlt dort `window.__anzeige` (neu geladen), kommen `weg` und `bereit`.
    func rufe(_ js: String)
}

/// Alle Geräte am Kabel. Methoden und Rückrufe laufen auf der Hauptwarteschlange.
public protocol Geraetequelle: AnyObject {
    var bereit: ((Anzeige) -> Void)? { get set }            // Seite hat geantwortet, ist aber noch zu schreiben
    var weg: ((Anzeige) -> Void)? { get set }
    var gemeldet: ((Anzeige, String) -> Void)? { get set }  // JSON-Text aus postMessage(…)
    func start()
}

/// Deutsch oder Englisch, nach der Sprache des Macs.
public func t(_ deutsch: String, _ englisch: String) -> String { Locale.preferredLanguages.first?.hasPrefix("de") == true ? deutsch : englisch }

/// Text als JavaScript-Zeichenkette mit Anführungszeichen. U+2028 und U+2029 sind in JSON erlaubt, brechen aber älteres JavaScript.
public func jsText(_ s: String) -> String {
    let d = try! JSONSerialization.data(withJSONObject: s, options: [.fragmentsAllowed, .withoutEscapingSlashes])
    return String(decoding: d, as: UTF8.self).replacingOccurrences(of: "\u{2028}", with: "\\u2028").replacingOccurrences(of: "\u{2029}", with: "\\u2029")
}
