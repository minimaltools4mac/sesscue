import Foundation

/// Das Programm, zu dem eine ausführbare Datei gehört; nil, wenn es kein Fenster hat.
public func programmAus(_ pfad: String) -> String? {
    // Apples git und Python liegen im Xcode-Ordner: Ein Skript, das damit Claude startet, läuft nicht in Xcode.
    guard let ende = pfad.range(of: ".app/"), !pfad[ende.upperBound...].hasPrefix("Contents/Developer/") else { return nil }
    let app = String(pfad[..<ende.lowerBound]) + ".app"
    return hatFenster(app) ? app : nil
}

/// Claude Code steckt selbst in einem `claude.app`, Python in einem `Python.app`: Beide haben kein Fenster.
public func hatFenster(_ app: String) -> Bool { !app.hasSuffix("/claude.app") && !app.hasSuffix("/Python.app") }
