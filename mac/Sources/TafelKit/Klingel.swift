import Foundation

/// Entscheidet, welche Karten jetzt klingeln: jeder `anlass` höchstens einmal.
public struct Klingelregel {
    public enum Lage { case frei, mikrofon, stumm }     // stumm: Bildschirme aus oder „Klingeln“ ausgeschaltet
    private var zuletzt: [String: Double] = [:]
    private let start: Double

    /// Was vor dem Programmstart war, klingelt nicht.
    public init(start: Double) { self.start = start }

    /// `lage` wird nur gefragt, wenn etwas klingeln will.
    public mutating func pruefe(_ z: Zustand, _ lage: @autoclosure () -> Lage) -> [Zustand.Sitzung] {
        var gesehen = Set<String>()     // dieselbe Sitzung kann zweimal offen sein
        let neu = z.fehler != nil ? [] : z.sitzungen.filter { ($0.anlass ?? 0) > zuletzt[$0.id] ?? start && gesehen.insert($0.id).inserted }
        guard !neu.isEmpty, case let lage = lage(), lage != .mikrofon else { return [] }     // die nächste Prüfung holt es nach
        for s in neu { zuletzt[s.id] = s.anlass }
        return lage == .stumm ? [] : neu
    }
}

/// Wortlaut der Ansage für alle Karten, die gerade klingeln.
public func ansage(_ karten: [Zustand.Sitzung], deutsch: Bool = TafelKit.deutsch) -> String {
    func t(_ de: String, _ en: String) -> String { deutsch ? de : en }
    func gesprochen(_ s: String) -> String { s.replacingOccurrences(of: "[-_\\[\\]]+", with: " ", options: .regularExpression) }
    guard karten.count > 1 else {
        guard let k = karten.first else { return "" }
        let p = gesprochen(k.projekt)
        // „[[…]]“ sind für `say` Steuerbefehle
        if let s = k.satz?.replacingOccurrences(of: "[\\[\\]]+", with: " ", options: .regularExpression) { return s.hasSuffix("?") ? t("\(p) fragt: \(s)", "\(p) asks: \(s)") : "\(p): \(s)" }
        switch k.grund {
        case "freigabe": return t("\(p) möchte eine Freigabe.", "\(p) needs your approval.")
        case "antwort": return t("\(p) wartet auf Ihre Antwort.", "\(p) is waiting for your reply.")
        case "fehler": return t("\(p) ist mit einem Fehler abgebrochen.", "\(p) stopped with an error.")
        default: return t("\(p) ist fertig.", "\(p) is done.")
        }
    }
    var namen: [String] = []
    for k in karten where !namen.contains(gesprochen(k.projekt)) { namen.append(gesprochen(k.projekt)) }
    let zahlen = deutsch ? ["Zwei", "Drei", "Vier", "Fünf", "Sechs", "Sieben", "Acht", "Neun", "Zehn", "Elf", "Zwölf"]
        : ["Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"]
    let zahl = karten.count <= 12 ? zahlen[karten.count - 2] : "\(karten.count)"
    let liste = namen.count == 1 ? namen[0] : namen.dropLast().joined(separator: ", ") + t(" und ", " and ") + namen.last!
    return t("\(zahl) Sitzungen warten: \(liste).", "\(zahl) sessions are waiting: \(liste).")
}
