import AVFoundation
import SwiftUI
import TafelKit

/// `@State` ist ab dem SDK von macOS 27 ein Makro, das nur Xcode mitbringt. Der Umweg über den Typ baut auch mit den Command Line Tools.
private typealias Merker = SwiftUI.State

/// Alle Werte liegen in UserDefaults; `projekte` überschreibt sie je Projektordner.
enum Werte {
    static let vorgaben: [String: Any] = ["klingeln": true, "ton": "Glass", "tonLaut": 1.0, "farbe": "Blau", "leuchtdauer": 3, "ansagen": false, "ansageLaut": 0.7, "stimme": "", "zeigen": false, "mikrofonStill": true, "auswahl": Auswahl.offene.rawValue, "connector": true]
    static let farben: [(String, NSColor)] = [
        ("Blau", NSColor(srgbRed: 0.29, green: 0.61, blue: 0.95, alpha: 1)), ("Pink", NSColor(srgbRed: 1, green: 0.31, blue: 0.64, alpha: 1)),
        ("Lila", NSColor(srgbRed: 0.65, green: 0.42, blue: 0.96, alpha: 1)), ("Türkis", NSColor(srgbRed: 0.16, green: 0.78, blue: 0.75, alpha: 1)),
        ("Rot", NSColor(srgbRed: 1, green: 0.35, blue: 0.32, alpha: 1)), ("Gelb", NSColor(srgbRed: 1, green: 0.84, blue: 0.1, alpha: 1)),
        ("Weiß", NSColor(srgbRed: 0.95, green: 0.95, blue: 0.96, alpha: 1)),
        // im größeren Farbraum P3, den neuere Bildschirme zeigen
        ("Neongrün", NSColor(displayP3Red: 0.2, green: 1, blue: 0, alpha: 1)), ("Neonpink", NSColor(displayP3Red: 1, green: 0, blue: 0.75, alpha: 1)),
        ("Neonorange", NSColor(displayP3Red: 1, green: 0.4, blue: 0, alpha: 1))]
    static let keinTon = "Kein Ton"
    /// Gespeichert wird immer der deutsche Name, gezeigt der passende.
    static func anzeige(_ name: String) -> String { t(name, englisch[name] ?? name) }
    private static let englisch = ["Blau": "Blue", "Pink": "Pink", "Lila": "Purple", "Türkis": "Teal", "Rot": "Red", "Gelb": "Yellow", "Weiß": "White",
        "Neongrün": "Neon Green", "Neonpink": "Neon Pink", "Neonorange": "Neon Orange", "Kein Ton": "No Sound"]

    private static var projekte: [String: [String: Any]] {
        get { UserDefaults.standard.dictionary(forKey: "projekte") as? [String: [String: Any]] ?? [:] }
        set { UserDefaults.standard.set(newValue, forKey: "projekte") }
    }
    static func wert<T>(_ name: String, _ ordner: String?) -> T {
        (eigener(name, ordner) ?? UserDefaults.standard.object(forKey: name)) as? T ?? vorgaben[name] as! T
    }
    static func eigener(_ name: String, _ ordner: String?) -> Any? { ordner.flatMap { projekte[$0]?[name] } }
    static func setze(_ name: String, _ ordner: String, _ wert: Any?) { projekte[ordner, default: [:]][name] = wert }

    static func farbe(_ ordner: String?) -> NSColor { let n: String = wert("farbe", ordner); return farben.first { $0.0 == n }?.1 ?? farben[0].1 }
    /// Ob irgendwo gezeigt wird, worum es geht: Nur dann soll der Hook Antworten ablegen.
    static var zeigtIrgendwo: Bool { wert("zeigen", nil) || projekte.values.contains { $0["zeigen"] as? Bool == true } }

    /// Namen aller Töne, eigene aus ~/Library/Sounds zuerst gesucht.
    static var toene: [String] { Set(tonOrdner.flatMap { (try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)) ?? [] }
        .filter { ["aiff", "aif", "wav", "m4a", "caf", "mp3"].contains($0.pathExtension.lowercased()) }.map { $0.deletingPathExtension().lastPathComponent }).sorted() }
    static func tonDatei(_ name: String) -> URL? {
        tonOrdner.lazy.flatMap { (try? FileManager.default.contentsOfDirectory(at: $0, includingPropertiesForKeys: nil)) ?? [] }.first { $0.deletingPathExtension().lastPathComponent == name }
    }
    private static let tonOrdner = [FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Sounds"), URL(fileURLWithPath: "/System/Library/Sounds")]
    /// Geladene Stimmen in der Sprache des Macs, die besten zuerst. Die einfachen klingen blechern und fehlen deshalb;
    /// die Siri-Stimmen gibt Apple anderen Programmen nicht frei.
    static var stimmen: [AVSpeechSynthesisVoice] {
        let sprache = Locale.current.language.languageCode?.identifier ?? "en"
        return AVSpeechSynthesisVoice.speechVoices().filter { $0.language.hasPrefix(sprache) && $0.quality != .default }
            .sorted { ($1.quality.rawValue, $0.name) < ($0.quality.rawValue, $1.name) }
    }
    static let claudeDatei = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".claude/settings.json")
}

/// Was das Fenster nicht selbst weiß.
final class Lage: ObservableObject { @Published var letzteMeldung: String?; @Published var stimmen: [AVSpeechSynthesisVoice] = []; @Published var connector = Connector.stand }

struct EinstellungenAnsicht: View {
    @ObservedObject var lage: Lage
    var probe: (String) -> Void
    var hallo: () -> Void
    var stimmprobe: () -> Void
    var zeigenGeaendert: () -> Void
    var codexGeaendert: () -> Void
    var connectorGeaendert: () -> Void
    @AppStorage("klingeln") private var klingeln = true
    @AppStorage("ton") private var ton = "Glass"
    @AppStorage("tonLaut") private var tonLaut = 1.0
    @AppStorage("farbe") private var farbe = "Blau"
    @AppStorage("leuchtdauer") private var leuchtdauer = 3
    @AppStorage("ansagen") private var ansagen = false
    @AppStorage("ansageLaut") private var ansageLaut = 0.7
    @AppStorage("stimme") private var stimme = ""
    @AppStorage("zeigen") private var zeigen = false
    @AppStorage("mikrofonStill") private var mikrofonStill = true
    @AppStorage("connector") private var connector = true
    @AppStorage("auswahl") private var auswahl = Auswahl.offene.rawValue
    @Merker private var eingetragen = Verbinden.eingetragen(Werte.claudeDatei)
    @Merker private var codexEingetragen = Verbinden.eingetragen(Codex.datei, .codex)
    @Merker private var fehler: String?

    var body: some View {
        Form {
            Section {
                Picker(selection: $auswahl) {
                    Text(t("Nur offene", "Open only")).tag(Auswahl.offene.rawValue)
                    Text(t("Letzte 24 Stunden", "Last 24 hours")).tag(Auswahl.tag.rawValue)
                    Text(t("Alle laufenden", "All running")).tag(Auswahl.alle.rawValue)
                } label: { Text(t("Sitzungen zeigen", "Show sessions")); Text(auswahlText) }.onChange(of: auswahl) { zeigenGeaendert() }
            }
            Section {
                LabeledContent(t("Klingeln, wenn eine Sitzung Sie braucht", "Chime when a session needs you")) {
                    regler(t("Lautstärke des Tons", "Chime volume"), $tonLaut, ab: 0.3) { probe(ton) }     // die Töne sind leiser als die Stimme
                    Toggle(t("Klingeln", "Chime"), isOn: $klingeln).labelsHidden().toggleStyle(.switch).controlSize(.mini)
                }
                Picker(t("Ton", "Sound"), selection: $ton) { ForEach(Werte.toene + [Werte.keinTon], id: \.self) { Text(Werte.anzeige($0)) } }.onChange(of: ton) { _, neu in probe(neu) }
                Toggle(t("Still, solange das Mikrofon an ist", "Stay silent while the microphone is on"), isOn: $mikrofonStill)
                LabeledContent(t("Ansagen", "Announce")) {
                    regler(t("Lautstärke der Ansagen", "Announcement volume"), $ansageLaut, ab: 0.15, hallo)
                    Toggle(t("Ansagen", "Announce"), isOn: $ansagen).labelsHidden().toggleStyle(.switch).controlSize(.mini)
                }
                LabeledContent {
                    Picker(t("Stimme", "Voice"), selection: $stimme) {
                        Text(t("Systemstimme", "System Voice")).tag("")
                        ForEach(lage.stimmen, id: \.identifier) { Text($0.name).tag($0.identifier) }
                    }.labelsHidden().fixedSize().onChange(of: stimme) { stimmprobe() }
                    Button(t("Laden …", "Get More…")) { NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Accessibility-Settings.extension?SpokenContent")!) }
                } label: { Text(t("Stimme", "Voice")); if lage.stimmen.isEmpty { Text(t("Bessere gibt es kostenlos: „Laden …“, dann bei „Systemstimme“ auf ⓘ.", "Better ones are free: “Get More…”, then ⓘ next to “System voice”.")) } }
            }
            Section {
                Toggle(isOn: $zeigen) { Text(t("Zeigen, worum es geht", "Show what it’s about"))
                    Text(t("Liest die letzte Antwort jeder Sitzung nur auf diesem Mac und hebt sie nicht auf. Ein verbundenes iPad oder iPhone zeigt den Satz mit.",
                           "Reads each session’s latest reply on this Mac only and doesn’t keep it. A connected iPad or iPhone shows the sentence, too.")) }
                    .onChange(of: zeigen) { zeigenGeaendert() }
                LabeledContent(t("Rahmenfarbe", "Highlight color")) {
                    HStack(spacing: 4) {
                        Image(systemName: "timer").foregroundStyle(.secondary)
                        Slider(value: Binding(get: { Double(Leuchtdauer.stelle(leuchtdauer)) }, set: { leuchtdauer = Leuchtdauer.stufen[Int($0.rounded())] }),
                               in: 0...Double(Leuchtdauer.stufen.count - 1)) { Text(t("Leuchtdauer", "Highlight duration")) }.labelsHidden()
                        Text(t("\(leuchtdauer) Sek.", "\(leuchtdauer) sec")).monospacedDigit().foregroundStyle(.secondary).frame(width: 50, alignment: .trailing)
                    }.frame(width: 175).help(t("Wie lange der Rahmen leuchtet", "How long the highlight stays"))
                    Picker(t("Rahmenfarbe", "Highlight color"), selection: $farbe) { ForEach(Werte.farben, id: \.0) { f in Label { Text(Werte.anzeige(f.0)) } icon: { Image(nsImage: Self.punkt(f.1)) }.tag(f.0) } }.labelsHidden().fixedSize()
                }
            } footer: { Text(t("Ton, Farbe und Ansage lassen sich je Projekt ändern: Rechtsklick auf eine Karte.", "Sound, color, and announcements can be set per project: right-click a card.")).foregroundStyle(.secondary).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading) }
            if lage.connector != .fehlt {
                Section {
                    Toggle(isOn: $connector) { Text(t("Tafel auf iPad oder iPhone zeigen", "Show the board on iPad or iPhone"))
                        Text(lage.connector == .bereit ? t("SessCue startet dafür den SessCue Connector mit.", "SessCue starts SessCue Connector for this.")
                             : t("Öffnen Sie SessCue Connector einmal selbst im Ordner „Programme“. Danach startet SessCue ihn mit.", "Open SessCue Connector once yourself in the Applications folder. After that, SessCue starts it for you.")) }
                        .onChange(of: connector) { connectorGeaendert() }
                }
            }
            Section {
                LabeledContent("Claude Code") {
                    Text(eingetragen ? (lage.letzteMeldung.map { t("Verbunden, letzte Meldung \($0) Uhr", "Connected, last event at \($0)") } ?? t("Eingetragen, noch keine Meldung", "Set up, no events yet")) : t("Nicht verbunden", "Not connected")).foregroundStyle(.secondary)
                    knopf($eingetragen, Werte.claudeDatei, .claude)
                }
                if FileManager.default.fileExists(atPath: Codex.ordner.path) {
                    LabeledContent {
                        Text(codexEingetragen ? t("Verbunden", "Connected") : t("Nicht verbunden", "Not connected")).foregroundStyle(.secondary)
                        knopf($codexEingetragen, Codex.datei, .codex, codexGeaendert)
                    } label: { Text("Codex"); if codexEingetragen { Text(t("Codex fragt beim nächsten Start im Terminal einmal nach: „Trust all and continue“ wählen.", "The next time Codex starts in the terminal, it asks once: choose “Trust all and continue”.")) } }
                }
                if let fehler { Text(fehler).foregroundStyle(.red) }
            }
        }
        .formStyle(.grouped).frame(width: 500).fixedSize(horizontal: false, vertical: true)
    }

    private var auswahlText: String {
        switch Auswahl(rawValue: auswahl) ?? .offene {
        case .offene: t("Was im Terminal offen ist, auch im Dock abgelegt. Aus den Desktop-Apps, was in den letzten 24 Stunden benutzt wurde.", "What’s open in the terminal, even if minimized. From the desktop apps, what was used in the last 24 hours.")
        case .tag: t("Was in den letzten 24 Stunden benutzt wurde.", "What was used in the last 24 hours.")
        case .alle: t("Alles, was gerade läuft, auch ohne offenes Fenster.", "Everything that’s running, even without an open window.")
        }
    }

    private func knopf(_ an: Binding<Bool>, _ datei: URL, _ ziel: Ziel, _ danach: @escaping () -> Void = {}) -> some View {
        Button(an.wrappedValue ? t("Trennen", "Disconnect") : t("Verbinden", "Connect")) {
            let e = an.wrappedValue ? Verbinden.trennen(datei, ziel) : Verbinden.verbinden(datei, ziel)
            if case .fehler(let t) = e { fehler = t } else { fehler = nil }
            an.wrappedValue = Verbinden.eingetragen(datei, ziel)
            danach()
        }
    }

    /// Beim Loslassen kommt ein Beispiel.
    private func regler(_ name: String, _ wert: Binding<Double>, ab: Double, _ beispiel: @escaping () -> Void) -> some View {
        HStack(spacing: 4) {
            Image(systemName: "speaker.wave.2.fill").foregroundStyle(.secondary)
            Slider(value: wert, in: ab...1, onEditingChanged: { zieht in if !zieht { beispiel() } }) { Text(name) }.labelsHidden()
        }.frame(width: 105).help(name)
    }

    static func punkt(_ f: NSColor) -> NSImage {
        NSImage(size: NSSize(width: 12, height: 12), flipped: false) { r in f.setFill(); NSBezierPath(ovalIn: r).fill(); return true }
    }
}
