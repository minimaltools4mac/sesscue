import Foundation

/// Worum es in einer Antwort geht, wörtlich: die letzte Frage in den letzten drei Absätzen, sonst der erste Satz.
public func satz(aus antwort: String) -> String? {
    func ohne(_ s: String, _ muster: String, _ ersatz: String = "") -> String { s.replacingOccurrences(of: muster, with: ersatz, options: .regularExpression) }
    let zeilen = ohne(antwort, "(?s)```.*?(```|$)").components(separatedBy: .newlines)
        .filter { $0.range(of: #"^\s*(\||[-*_=]{3,}\s*$|result:|needs input:|failed:|$)"#, options: .regularExpression) == nil }
        .map { ohne(ohne($0, #"^\s*(#+|[-*•>]|\d+\.)\s+"#), #"\[([^\]]+)\]\([^)]*\)"#, "$1") }
        .map { ohne($0, "[*`]|__").trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }

    for zeile in zeilen.suffix(3).reversed() {
        guard let frage = saetze(zeile).last(where: { $0.trimmingCharacters(in: CharacterSet(charactersIn: "\"“”»«)")).hasSuffix("?") }) else { continue }
        // Einleitung weg: „Das müssen Sie entscheiden: Soll ich …?“, aber nicht „Welche Farbe: Blau oder Pink?“
        if let punkt = letzter(#":\s+(?=[\p{Lu}„"“])"#, in: frage),
           frage[punkt.upperBound...].split(separator: " ").count >= 5 { return gekuerzt(String(frage[punkt.upperBound...])) }
        return gekuerzt(frage)
    }
    // Überschriften wie „Ergebnis“ sagen nichts: die erste Zeile mit Satzzeichen, sonst die erste überhaupt.
    guard let zeile = zeilen.first(where: { $0.range(of: #"[.!?:…]"#, options: .regularExpression) != nil }) ?? zeilen.first else { return nil }
    let teile = saetze(zeile)
    let erster = teile[0].count < 16 && teile.count > 1 ? teile[0] + " " + teile[1] : teile[0]      // „Erledigt. Die drei …“
    return gekuerzt(ohne(erster, #":$"#, "."))
}

/// Trennt nach Satzende vor einem Großbuchstaben, nicht nach „z. B.“, „z.B.“, „Nr.“ oder „28.“
private func saetze(_ zeile: String) -> [String] {
    let muster = #"(?<!(^|[\s(„"])(\p{L}|\d{1,2}|Nr|Dr|St|Mr|Ms|ca|vs)\.)(?<![\s(]\p{L}\.\p{L}\.)(?<=[.!?…]|[.!?…]["“”»)])\s+(?=[\p{Lu}\d„"“«(])"#
    let r = try! NSRegularExpression(pattern: muster), ns = zeile as NSString
    var ab = 0, teile: [String] = []
    for t in r.matches(in: zeile, range: NSRange(location: 0, length: ns.length)) {
        teile.append(ns.substring(with: NSRange(location: ab, length: t.range.location - ab))); ab = t.range.upperBound
    }
    return teile + [ns.substring(from: ab)]
}

private func letzter(_ muster: String, in s: String) -> Range<String.Index>? {
    let r = try! NSRegularExpression(pattern: muster)
    return r.matches(in: s, range: NSRange(s.startIndex..., in: s)).last.flatMap { Range($0.range, in: s) }
}

private func gekuerzt(_ s: String) -> String { s.count <= 300 ? s : s.prefix(299) + "…" }
