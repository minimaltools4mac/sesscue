import CoreGraphics

/// Wie lange der Rahmen leuchtet, in Sekunden: erst fein, dann in Fünfer- und Zehnerschritten.
public enum Leuchtdauer {
    public static let stufen = Array(1...10) + Array(stride(from: 15, through: 50, by: 5)) + [60, 70, 80, 90]
    /// Stelle der nächstgelegenen Stufe, für den Schieber.
    public static func stelle(_ sekunden: Int) -> Int { stufen.indices.min { abs(stufen[$0] - sekunden) < abs(stufen[$1] - sekunden) }! }
}

public struct FensterLage: Sendable {
    public var nummer: Int, lage: CGRect
    public init(nummer: Int, lage: CGRect) { self.nummer = nummer; self.lage = lage }
}

/// Lage eines Fensters, wenn es zu sehen ist und kein anderes darüber liegt. `liste` geht von vorn nach hinten.
public func freieLage(_ nummer: Int, in liste: [FensterLage]) -> CGRect? {
    guard let i = liste.firstIndex(where: { $0.nummer == nummer }) else { return nil }
    let lage = liste[i].lage
    // Ein paar Punkte Überlappung haben auch Fenster, die nebeneinander liegen.
    return liste[..<i].contains { let s = $0.lage.intersection(lage); return s.width > 20 && s.height > 20 } ? nil : lage
}
