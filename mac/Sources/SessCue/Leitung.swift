import Foundation

/// Verbindung zum Programm „SessCue Connector“, das die Tafel auf iPad oder iPhone bringt. Nachrichten wie in app/connector/README.de.md, „Für Programmierer“.
/// Ein Lese-Thread verbindet, liest und schließt; gesendet wird von einer eigenen Warteschlange.
final class Leitung {
    static let hoechstens = 1 << 20
    /// Für Proben: `-anschluss <Pfad>` beim Start.
    private static let pfad = UserDefaults.standard.string(forKey: "anschluss") ?? ordner.appendingPathComponent("socket").path
    static let ordner = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/SessCue Connector")
    var verbunden: (() -> Void)?            // das Programm läuft und hat sich begrüßt
    var tipp: ((String) -> Void)?
    private let sendet = DispatchQueue(label: "leitung.senden")
    private var fd: Int32 = -1              // nur auf `sendet`

    func start() { Thread.detachNewThread { [self] in while true { autoreleasepool { if Connector.an { versuche() } }; sleep(2) } } }

    func trenne() { sendet.async { [self] in if fd >= 0 { shutdown(fd, SHUT_RDWR) } } }

    func sende(_ nachricht: [String: Any]) {
        guard let d = try? JSONSerialization.data(withJSONObject: nachricht, options: .withoutEscapingSlashes), d.count <= Self.hoechstens else { return }
        sendet.async { [self] in
            guard fd >= 0 else { return }
            var rahmen = withUnsafeBytes(of: UInt32(d.count).bigEndian) { Data($0) }; rahmen.append(d)
            if !Self.schreibe(fd, rahmen) { shutdown(fd, SHUT_RDWR) }
        }
    }

    private func versuche() {
        guard let s = Self.verbinde() else { return }
        defer { close(s) }
        Self.frist(s, SO_RCVTIMEO, 3); Self.frist(s, SO_SNDTIMEO, 5)
        guard let h = Self.nachricht(s), h["type"] as? String == "hello", h["app"] as? String == "sesscue-connector", h["format"] as? Int == 1 else { return }
        Self.frist(s, SO_RCVTIMEO, 0)
        sendet.sync { fd = s }
        verbunden?()
        while let n = autoreleasepool(invoking: { Self.nachricht(s) }) {
            if n["art"] as? String == "tipp", let id = n["id"] as? String { tipp?(id) }
        }
        sendet.sync { fd = -1 }
    }

    private static func verbinde() -> Int32? {
        var a = sockaddr_un(); a.sun_family = sa_family_t(AF_UNIX)
        guard pfad.utf8.count < MemoryLayout.size(ofValue: a.sun_path) else { return nil }
        withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: pfad.utf8) }
        let s = socket(AF_UNIX, SOCK_STREAM, 0)
        guard s >= 0 else { return nil }
        var ja: Int32 = 1
        setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &ja, 4)
        let ok = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
        if ok == 0 { return s }
        close(s); return nil
    }

    // MARK: Lesen und Schreiben

    private static func nachricht(_ s: Int32) -> [String: Any]? {
        guard let k = lies(s, 4) else { return nil }
        let n = Int(k.withUnsafeBytes { UInt32(bigEndian: $0.loadUnaligned(as: UInt32.self)) })
        guard n > 0, n <= hoechstens, let d = lies(s, n) else { return nil }
        return try? JSONSerialization.jsonObject(with: d) as? [String: Any]
    }

    private static func lies(_ s: Int32, _ anzahl: Int) -> Data? {
        var d = Data(count: anzahl), da = 0
        while da < anzahl {
            let n = d.withUnsafeMutableBytes { read(s, $0.baseAddress! + da, anzahl - da) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { return nil }
            da += n
        }
        return d
    }

    private static func schreibe(_ s: Int32, _ d: Data) -> Bool {
        var weg = 0
        while weg < d.count {
            let n = d.withUnsafeBytes { write(s, $0.baseAddress! + weg, d.count - weg) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { return false }
            weg += n
        }
        return true
    }

    private static func frist(_ s: Int32, _ art: Int32, _ sekunden: Int) {
        var t = timeval(tv_sec: sekunden, tv_usec: 0)
        setsockopt(s, SOL_SOCKET, art, &t, socklen_t(MemoryLayout<timeval>.size))
    }
}
