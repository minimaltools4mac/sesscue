import AVFoundation
import CoreAudio
import TafelKit

/// Spielt Ton und Ansage nacheinander. Alles auf einer Warteschlange.
final class Klingel {
    private let schlange = DispatchQueue(label: "klingel")

    func spiele(ton: String, ansage: String?) {
        schlange.async { [self] in
            // Die Stimme braucht gut eine Sekunde: Sie entsteht, während der Ton läuft.
            let datei = Self.ablage("ansage")
            defer { try? FileManager.default.removeItem(at: datei) }
            let p = ansage.flatMap { Self.sprich($0, datei) }
            if let u = Werte.tonDatei(ton) { gibAus(u, Self.laut("tonLaut")) }
            if let p { p.waitUntilExit(); gibAus(datei, Self.laut("ansageLaut")) }
        }
    }

    /// „Hallo“ in der eingestellten Lautstärke. Vorbereitet, damit es beim Loslassen des Reglers sofort kommt.
    func bereiteBeispielVor() { schlange.async { Self.sprich(t("Hallo", "Hello"), Self.ablage("hallo"))?.waitUntilExit() } }
    func beispiel() { schlange.async { [self] in gibAus(Self.ablage("hallo"), Self.laut("ansageLaut")) } }

    /// Der Regler geht gleichmäßig nach Gehör, die Tonausgabe nach Pegel: daher zum Quadrat.
    private static func laut(_ regler: String) -> Float { let r: Double = Werte.wert(regler, nil); return Float(r * r) }
    private static func ablage(_ name: String) -> URL { FileManager.default.temporaryDirectory.appendingPathComponent("sesscue-\(name).m4a") }
    private static func sprich(_ text: String, _ datei: URL) -> Process? {
        let stimme: String = Werte.wert("stimme", nil)      // fehlt sie inzwischen, nimmt `say` die Systemstimme
        let p = Process(); p.executableURL = URL(fileURLWithPath: "/usr/bin/say"); p.arguments = (stimme.isEmpty ? [] : ["-v", stimme]) + ["-o", datei.path, "--data-format=aac", "--", text]
        return (try? p.run()) == nil ? nil : p
    }

    private func gibAus(_ datei: URL, _ laut: Float) {
        guard let d = try? Data(contentsOf: datei), let s = try? AVAudioPlayer(data: d) else { return }
        s.volume = laut; s.play()
        Thread.sleep(forTimeInterval: s.duration + 0.1)
        s.stop()
    }

    /// Ob ein Programm gerade das Mikrofon benutzt. `CoreSpeech` („Hey Siri“) hört immer zu und zählt nicht.
    static func mikrofonAn() -> Bool {
        func lies<T: BitwiseCopyable>(_ o: AudioObjectID, _ was: AudioObjectPropertySelector, _ leer: T) -> [T] {
            var a = AudioObjectPropertyAddress(mSelector: was, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain), n = UInt32(0)
            guard AudioObjectGetPropertyDataSize(o, &a, 0, nil, &n) == noErr, n > 0 else { return [] }
            var w = [T](repeating: leer, count: Int(n) / MemoryLayout<T>.stride)
            return AudioObjectGetPropertyData(o, &a, 0, nil, &n, &w) == noErr ? w : []
        }
        return lies(AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyProcessObjectList, AudioObjectID(0)).contains { o in
            guard lies(o, kAudioProcessPropertyIsRunningInput, UInt32(0)).first == 1 else { return false }
            var a = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyBundleID, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
            var n = UInt32(MemoryLayout<CFString?>.size), name: Unmanaged<CFString>?
            guard AudioObjectGetPropertyData(o, &a, 0, nil, &n, &name) == noErr else { return true }
            return name?.takeRetainedValue() as String? != "com.apple.CoreSpeech"
        }
    }
}
