import Foundation
import Naht

/// Datei-Socket und Nachrichten nach README.de.md, „Für Programmierer“: 4 Byte Länge (big endian) + JSON.
enum Sockel {
    static let hoechstens = 1 << 20

    struct Fehler: Error, CustomStringConvertible {
        let description: String
        init(_ text: String) { description = text }
    }

    /// Zu lange Pfade werden nie gekürzt.
    static func adresse(_ pfad: String) throws -> sockaddr_un {
        var a = sockaddr_un(); a.sun_family = sa_family_t(AF_UNIX)
        guard pfad.utf8.count < MemoryLayout.size(ofValue: a.sun_path) else {
            throw Fehler(t("Der Pfad für den Anschluss ist zu lang: \(pfad)", "The socket path is too long: \(pfad)"))
        }
        withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: pfad.utf8) }
        return a
    }

    static func mit<R>(_ a: sockaddr_un, _ tue: (UnsafePointer<sockaddr>, socklen_t) -> R) -> R {
        var a = a
        return withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { tue($0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
    }

    static func neu() -> Int32 {
        let s = socket(AF_UNIX, SOCK_STREAM, 0)
        einstellen(s)
        return s
    }

    /// Kein SIGPIPE, und Senden gibt nach 5 s auf.
    static func einstellen(_ s: Int32) {
        var ja: Int32 = 1
        setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &ja, 4)
        frist(s, SO_SNDTIMEO, 5)
    }

    static func frist(_ s: Int32, _ art: Int32, _ sekunden: Int) {
        var t = timeval(tv_sec: sekunden, tv_usec: 0)
        setsockopt(s, SOL_SOCKET, art, &t, socklen_t(MemoryLayout<timeval>.size))
    }

    static func verbinde(_ pfad: String) -> Int32? {
        guard let a = try? adresse(pfad) else { return nil }
        let s = neu()
        guard s >= 0 else { return nil }
        if mit(a, { connect(s, $0, $1) }) == 0 { return s }
        close(s); return nil
    }

    /// Nächste Nachricht, roh und gelesen. `nil`: Ende, zu groß oder unlesbar.
    static func nachricht(_ s: Int32) -> (roh: Data, inhalt: [String: Any])? {
        guard let k = lies(s, 4) else { return nil }
        let n = Int(k.withUnsafeBytes { UInt32(bigEndian: $0.loadUnaligned(as: UInt32.self)) })
        guard n > 0, n <= hoechstens, let d = lies(s, n),
              let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { return nil }
        return (d, o)
    }

    static func sende(_ s: Int32, _ d: Data) -> Bool {
        var rahmen = withUnsafeBytes(of: UInt32(d.count).bigEndian) { Data($0) }; rahmen.append(d)
        var weg = 0
        while weg < rahmen.count {
            let n = rahmen.withUnsafeBytes { write(s, $0.baseAddress! + weg, rahmen.count - weg) }
            if n < 0, errno == EINTR { continue }
            if n <= 0 { return false }
            weg += n
        }
        return true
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
}
