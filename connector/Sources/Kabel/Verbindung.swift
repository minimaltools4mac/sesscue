import Foundation
import Security

enum Fehler: Error {
    case aufgelegt, zeit
    case keineKopplung              // das Gerät vertraut diesem Mac nicht (mehr)
    case abgelehnt(String)          // Fehlerwort von lockdown
    case verschluesselung           // Handschlag gescheitert oder falsches Gerät am Kabel
}

func plist(_ d: Data) -> [String: Any] { (try? PropertyListSerialization.propertyList(from: d, format: nil)) as? [String: Any] ?? [:] }
func alsPlist(_ o: [String: Any], _ f: PropertyListSerialization.PropertyListFormat = .xml) -> Data { try! PropertyListSerialization.data(fromPropertyList: o, format: f, options: 0) }
/// Sekunden, die nicht springen, wenn die Uhr gestellt wird.
func zeit() -> Double { ProcessInfo.processInfo.systemUptime }

// MARK: Dienst von macOS für Geräte am Kabel

enum Usbmuxd {
    /// Geräte am USB-Kabel mit ihrer Seriennummer; nil, wenn der Dienst nicht antwortet.
    static func geraete() -> [Int: String]? {
        guard let s = verbinde() else { return nil }
        defer { close(s) }
        guard let liste = frage(s, ["MessageType": "ListDevices"])?["DeviceList"] as? [[String: Any]] else { return nil }
        var g = [Int: String]()
        for d in liste {
            if let e = d["Properties"] as? [String: Any], e["ConnectionType"] as? String == "USB", let n = d["DeviceID"] as? Int, let serie = e["SerialNumber"] as? String { g[n] = serie }
        }
        return g
    }

    /// Kopplungsdaten dieses Macs für das Gerät. Sie bleiben im Speicher.
    static func kopplung(_ serie: String) throws -> [String: Any]? {
        guard let s = verbinde() else { throw Fehler.aufgelegt }
        defer { close(s) }
        guard let a = frage(s, ["MessageType": "ReadPairRecord", "PairRecordID": serie]) else { throw Fehler.aufgelegt }
        return (a["PairRecordData"] as? Data).map(plist)
    }

    static func rohr(_ geraet: Int, port: Int) throws -> Rohr {
        guard let port = UInt16(exactly: port), let s = verbinde() else { throw Fehler.aufgelegt }
        if frage(s, ["MessageType": "Connect", "DeviceID": geraet, "PortNumber": Int(port.bigEndian)])?["Number"] as? Int == 0 { return Rohr(s) }
        close(s); throw Fehler.aufgelegt
    }

    private static func verbinde() -> Int32? {
        let s = socket(AF_UNIX, SOCK_STREAM, 0)
        guard s >= 0 else { return nil }
        var ja: Int32 = 1, frist = timeval(tv_sec: 8, tv_usec: 0)
        setsockopt(s, SOL_SOCKET, SO_NOSIGPIPE, &ja, 4)
        setsockopt(s, SOL_SOCKET, SO_RCVTIMEO, &frist, socklen_t(MemoryLayout<timeval>.size))
        var a = sockaddr_un(); a.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutableBytes(of: &a.sun_path) { $0.copyBytes(from: "/var/run/usbmuxd".utf8) }
        let ok = withUnsafePointer(to: &a) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { connect(s, $0, socklen_t(MemoryLayout<sockaddr_un>.size)) } }
        if ok == 0 { return s }
        close(s); return nil
    }

    private static func frage(_ s: Int32, _ inhalt: [String: Any]) -> [String: Any]? {
        let p = alsPlist(inhalt.merging(["ProgName": "SessCue Connector", "ClientVersionString": "1", "kLibUSBMuxVersion": 3]) { a, _ in a })
        var d = Data()
        for z in [UInt32(p.count + 16), 1, 8, 1] { withUnsafeBytes(of: z.littleEndian) { d.append(contentsOf: $0) } }
        d += p
        guard d.withUnsafeBytes({ schreibeAlles(s, $0.baseAddress!, $0.count) }), let k = lies(s, 16) else { return nil }
        let n = Int(k.withUnsafeBytes { UInt32(littleEndian: $0.loadUnaligned(as: UInt32.self)) })
        return n < 16 ? nil : lies(s, n - 16).map(plist)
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

/// Falsch, wenn die Leitung zu ist oder 10 Sekunden lang stockt.
private func schreibeAlles(_ s: Int32, _ p: UnsafeRawPointer, _ anzahl: Int) -> Bool {
    var da = 0
    while da < anzahl {
        let n = write(s, p + da, anzahl - da)
        if n > 0 { da += n; continue }
        if n < 0, errno == EINTR { continue }
        guard n < 0, errno == EAGAIN else { return false }
        var w = pollfd(fd: s, events: Int16(POLLOUT), revents: 0)
        if poll(&w, 1, 10_000) == 0 { return false }
    }
    return true
}

// MARK: Leitung zu einem Anschluss des Geräts, offen oder verschlüsselt

/// Nur von einem Thread benutzen.
final class Rohr {
    private let s: Int32
    private var tls: SSLContext?

    init(_ s: Int32) { self.s = s; _ = fcntl(s, F_SETFL, O_NONBLOCK) }
    deinit { close(s) }

    func sende(_ d: Data) throws {
        try d.withUnsafeBytes { p in
            guard let tls else { if schreibeAlles(s, p.baseAddress!, p.count) { return } else { throw Fehler.aufgelegt } }
            var da = 0
            while da < p.count {
                var n = 0
                guard SSLWrite(tls, p.baseAddress! + da, p.count - da, &n) == noErr else { throw Fehler.aufgelegt }
                da += n
            }
        }
    }

    /// Was da ist; leer, wenn so lange nichts kommt oder am `wecker` etwas liegt. Wirft, wenn die Gegenseite aufgelegt hat.
    func lies(_ sekunden: Double, wecker: Int32 = -1) throws -> Data {
        var d = Data(count: 65536)
        for nochmal in [true, false] {
            var n = 0
            let r = d.withUnsafeMutableBytes { p in
                if let tls { return SSLRead(tls, p.baseAddress!, p.count, &n) }
                n = p.count; return rohLesen(UnsafeRawPointer(bitPattern: Int(s))!, p.baseAddress!, &n)
            }
            if n > 0 { return d.prefix(n) }
            guard r == errSSLWouldBlock else { throw Fehler.aufgelegt }
            if nochmal { warte(sekunden, wecker) }
        }
        return Data()
    }

    private func warte(_ sekunden: Double, _ wecker: Int32 = -1) {
        var w = [pollfd(fd: s, events: Int16(POLLIN), revents: 0), pollfd(fd: wecker, events: Int16(POLLIN), revents: 0)]
        poll(&w, 2, Int32(sekunden * 1000))
    }

    /// Verschlüsselung mit den Kopplungsdaten auf derselben Leitung. Die Gegenstelle muss genau das Zertifikat aus der Kopplung zeigen.
    func verschluessele(_ paar: [String: Any]) throws {
        guard let c = SSLCreateContext(nil, .clientSide, .streamType), let ich = Self.identitaet(paar), let soll = (paar["DeviceCertificate"] as? Data).flatMap(Self.der) else { throw Fehler.verschluesselung }
        SSLSetIOFuncs(c, rohLesen, rohSchreiben); SSLSetConnection(c, UnsafeRawPointer(bitPattern: Int(s)))
        SSLSetProtocolVersionMin(c, .tlsProtocol12); SSLSetSessionOption(c, .breakOnServerAuth, true); SSLSetCertificate(c, [ich] as CFArray)
        let ende = zeit() + 10
        var geprueft = false
        while true {
            switch SSLHandshake(c) {
            case noErr where geprueft: tls = c; return
            case errSSLWouldBlock where zeit() < ende: warte(1)
            case errSSLWouldBlock: throw Fehler.zeit
            case errSSLPeerAuthCompleted:
                var t: SecTrust?; SSLCopyPeerTrust(c, &t)
                guard let t, let z = (SecTrustCopyCertificateChain(t) as? [SecCertificate])?.first, SecCertificateCopyData(z) as Data == soll else { throw Fehler.verschluesselung }
                geprueft = true
            case errSSLClosedGraceful, errSSLClosedAbort, errSSLClosedNoNotify: throw Fehler.aufgelegt
            default: throw Fehler.verschluesselung
            }
        }
    }

    private static func der(_ pem: Data) -> Data? {
        Data(base64Encoded: String(decoding: pem, as: UTF8.self).split(whereSeparator: \.isNewline).filter { !$0.hasPrefix("-----") }.joined(), options: .ignoreUnknownCharacters)
    }

    /// Zertifikat und Schlüssel der Kopplung, ohne Umweg über Datei oder Schlüsselbund. `SecIdentityCreate` steht nicht in Apples Kopfdateien.
    private static func identitaet(_ paar: [String: Any]) -> SecIdentity? {
        typealias Bau = @convention(c) (CFAllocator?, SecCertificate, SecKey) -> Unmanaged<SecIdentity>?
        guard let zpem = paar["HostCertificate"] as? Data, let kpem = paar["HostPrivateKey"] as? Data, let zder = der(zpem), var k = der(kpem),
              let zert = SecCertificateCreateWithData(nil, zder as CFData), let bau = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "SecIdentityCreate") else { return nil }
        if String(decoding: kpem, as: UTF8.self).contains("BEGIN PRIVATE KEY") { k = Data(k.dropFirst(26)) }     // PKCS#8-Umschlag um den RSA-Schlüssel
        guard let key = SecKeyCreateWithData(k as CFData, [kSecAttrKeyType: kSecAttrKeyTypeRSA, kSecAttrKeyClass: kSecAttrKeyClassPrivate] as CFDictionary, nil) else { return nil }
        return unsafeBitCast(bau, to: Bau.self)(nil, zert, key)?.takeRetainedValue()
    }
}

/// Lese- und Schreibweg für SecureTransport; die „Verbindung“ ist die Nummer des Sockets.
private func rohLesen(_ v: SSLConnectionRef, _ p: UnsafeMutableRawPointer, _ anzahl: UnsafeMutablePointer<Int>) -> OSStatus {
    let s = Int32(Int(bitPattern: v)), soll = anzahl.pointee
    var da = 0
    defer { anzahl.pointee = da }
    while da < soll {
        let n = read(s, p + da, soll - da)
        if n > 0 { da += n; continue }
        if n < 0, errno == EINTR { continue }
        return n == 0 ? errSSLClosedGraceful : errno == EAGAIN ? errSSLWouldBlock : errSSLClosedAbort
    }
    return noErr
}
private func rohSchreiben(_ v: SSLConnectionRef, _ p: UnsafeRawPointer, _ anzahl: UnsafeMutablePointer<Int>) -> OSStatus {
    if schreibeAlles(Int32(Int(bitPattern: v)), p, anzahl.pointee) { return noErr }
    anzahl.pointee = 0; return errSSLClosedAbort
}

// MARK: lockdown, die Anmeldung am Gerät

final class Lockdown {
    private let geraet: Int, rohr: Rohr
    private var zerleger = Zerleger()

    init(_ geraet: Int) throws { self.geraet = geraet; rohr = try Usbmuxd.rohr(geraet, port: 62078) }

    func wert(_ name: String) throws -> String? { try frage(["Request": "GetValue", "Key": name])["Value"] as? String }

    func sitzung(_ paar: [String: Any]) throws {
        let a = try frage(["Request": "StartSession", "HostID": paar["HostID"] ?? "", "SystemBUID": paar["SystemBUID"] ?? ""])
        if let f = a["Error"] as? String { throw Fehler.abgelehnt(f) }
        guard a["EnableSessionSSL"] as? Bool == true else { throw Fehler.verschluesselung }       // nie unverschlüsselt weiter
        try rohr.verschluessele(paar)
    }

    /// Startet einen Dienst und verbindet sich mit ihm. Ob er Verschlüsselung will, sagt das Gerät.
    func dienst(_ name: String) throws -> (rohr: Rohr, verschluesselt: Bool) {
        let a = try frage(["Request": "StartService", "Service": name])
        guard let port = a["Port"] as? Int else { throw Fehler.abgelehnt(a["Error"] as? String ?? "") }
        return (try Usbmuxd.rohr(geraet, port: port), a["EnableServiceSSL"] as? Bool == true)
    }

    private func frage(_ inhalt: [String: Any]) throws -> [String: Any] {
        try rohr.sende(Zerleger.rahmen(alsPlist(inhalt.merging(["Label": "SessCue Connector"]) { a, _ in a })))
        let ende = zeit() + 8
        while zeit() < ende { if let d = try zerleger.nimm(try rohr.lies(1)).first { return plist(d) } }
        throw Fehler.zeit
    }
}
