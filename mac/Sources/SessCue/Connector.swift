import AppKit

/// Das zweite Programm „SessCue Connector“ für iPad und iPhone. Liegt es neben SessCue, startet SessCue es mit und beendet es auch wieder.
/// Lief es schon vorher, bleibt es unberührt: Dann braucht es vielleicht ein anderes Programm.
enum Connector {
    enum Stand { case fehlt, nieGeoeffnet, bereit }
    private static var gestartet: NSRunningApplication?         // nur, wenn SessCue es war
    private static let app = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("SessCue Connector.app")

    /// Beim ersten Öffnen hält macOS das Programm an, bis der Nutzer es erlaubt. Seinen Ordner legt es erst danach an; vorher zu starten brächte nur die Warnung.
    static var stand: Stand {
        !FileManager.default.fileExists(atPath: app.path) ? .fehlt : FileManager.default.fileExists(atPath: Leitung.ordner.path) ? .bereit : .nieGeoeffnet
    }
    static var an: Bool { Werte.wert("connector", nil) }

    static func gleicheAb() {
        guard an else { return beende() }
        guard stand == .bereit, NSRunningApplication.runningApplications(withBundleIdentifier: "io.github.sesscue.connector").isEmpty else { return }
        let k = NSWorkspace.OpenConfiguration(); k.activates = false; k.addsToRecentItems = false
        NSWorkspace.shared.openApplication(at: app, configuration: k) { a, _ in DispatchQueue.main.async { gestartet = a; if !an { beende() } } }
    }

    static func beende() { gestartet?.terminate(); gestartet = nil }
}
