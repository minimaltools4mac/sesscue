/// Welche Sitzungen auf der Tafel stehen; der Rest wird zugeklappt.
public enum Auswahl: String, CaseIterable, Sendable {
    case offene, tag, alle

    /// Die erste passende Regel gilt. `gearbeitet`: zuletzt; `erstGesehen`: wann sie seit dem Anlass zum ersten Mal angetippt wurde.
    func zeigt(_ e: ListenEintrag, gruppe: String, grund: String?, gearbeitet: Double, anlass: Double?, erstGesehen: Double?, jetzt: Double) -> Bool {
        if self == .alle || gruppe == "arbeitet" || grund == "freigabe" { return true }
        if self == .tag || e.app { return jetzt - gearbeitet <= 24 * 3600 }
        if e.offen { return true }
        // Selbst geschlossen: nur, was sich danach gemeldet hat, bis zum ersten Antippen.
        guard gruppe == "dran", let anlass, anlass > e.geschlossen ?? 0 else { return false }
        return jetzt - (erstGesehen ?? jetzt) <= 3
    }
}
