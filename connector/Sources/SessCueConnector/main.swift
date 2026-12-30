import Anschluss
import AppKit
import Kabel
import Naht
import ServiceManagement

// Befehl für Skripte: vor der Oberfläche abgezweigt, damit kein zweites Menüsymbol entsteht.
if CommandLine.arguments.count == 3, CommandLine.arguments[1] == "show" { Zeige.lauf(datei: CommandLine.arguments[2], pfad: Anschluss.standardPfad) }

/// Menüleisten-Programm: verbindet die Geräte am Kabel mit den Programmen am Anschluss.
final class Programm: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let kabel = Geraete(startseite: Startseite.html, symbolbild: Startsymbol.bild)
    private lazy var anschluss = Anschluss(quelle: kabel, pfad: Anschluss.standardPfad, dunkel: Self.bildschirmeAus)
    private var symbol: NSStatusItem!
    private var lagen: [(name: String, lage: Lage, sendeSymbol: Geraete.Sendeaktion?, unerprobt: String?)] = []

    func applicationDidFinishLaunching(_: Notification) {
        symbol = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let m = NSMenu(); m.delegate = self; symbol.menu = m
        kabel.lagen = { [self] in lagen = $0; zeichne() }
        zeichne()
        // Beim Anmelden können SessCue und der eigene Autostart ihn zugleich starten: Der zweite geht still wieder
        do { try anschluss.start() } catch is LaeuftSchon { exit(0) } catch { melde(t("Der Anschluss für Programme lässt sich nicht öffnen.", "The connection for apps can’t be opened."), "\(error)"); NSApp.terminate(nil) }
        kabel.start()
        if CommandLine.arguments.contains("--anmeldung"), SMAppService.mainApp.status != .enabled { anmeldung() }
    }

    private func zeichne() {
        let an = lagen.contains { $0.lage == .zeigt }
        symbol.button?.image = NSImage(systemSymbolName: an ? "ipad.landscape.badge.play" : "ipad.landscape", accessibilityDescription: "SessCue Connector")
            ?? NSImage(systemSymbolName: "ipad.landscape", accessibilityDescription: "SessCue Connector")
    }

    private static func satz(_ l: Lage) -> String {
        switch l {
        case .verbindet: t("wird verbunden … (Gerät entsperrt?)", "connecting… (is it unlocked?)")
        case .vertrautNicht: t("vertraut diesem Mac noch nicht: im Finder auswählen und „Vertrauen“ bestätigen", "doesn’t trust this Mac yet: select it in Finder and confirm “Trust”")
        case .schalterAus: t("Einstellungen → Safari (ab iOS 18: Apps → Safari) → Erweitert → „Web-Inspektor“ („Webinformationen“) einschalten",
                             "turn on Settings → Safari (iOS 18 or later: Apps → Safari) → Advanced → Web Inspector")
        case .nichtErprobt(let v): t("noch nicht erprobt mit System \(v)", "not tested with system \(v) yet")
        case .wartetAufSymbol: t("entsperren und Symbol „SessCue“ antippen (fehlt es: in Safari about:blank öffnen)",
                                  "unlock and tap the “SessCue” icon (not there yet? open about:blank in Safari)")
        case .wartetAufSeite: t("entsperren und Symbol „SessCue“ antippen (fehlt es: „Startsymbol schicken …“ oder in Safari neuer Tab mit \(Geraete.adresse))",
                                "unlock and tap the “SessCue” icon (not there yet? “Send Start Icon…” or a new Safari tab with \(Geraete.adresse))")
        case .zeigt: t("zeigt die Anzeige", "showing the display")
        }
    }

    func menuNeedsUpdate(_ m: NSMenu) {
        m.removeAllItems()
        if lagen.isEmpty { m.addItem(withTitle: t("Kein iPad oder iPhone am Kabel", "No iPad or iPhone connected by cable"), action: nil, keyEquivalent: "") }
        for g in lagen {
            m.addItem(withTitle: "\(g.name): \(Self.satz(g.lage))", action: nil, keyEquivalent: "")
            if let v = g.unerprobt {                                    // der Connector versucht es trotzdem
                m.addItem(withTitle: t("System \(v) ist noch nicht erprobt", "System \(v) has not been tested yet"), action: nil, keyEquivalent: "").indentationLevel = 1
            }
            guard let sende = g.sendeSymbol else { continue }
            let s = m.addItem(withTitle: t("Startsymbol schicken …", "Send Start Icon…"), action: #selector(schickeSymbol), keyEquivalent: "")
            s.target = self; s.representedObject = (g.name, sende)
        }
        m.addItem(.separator())
        let a = m.addItem(withTitle: t("Bei der Anmeldung starten", "Open at Login"), action: #selector(anmeldung), keyEquivalent: "")
        a.target = self; a.state = SMAppService.mainApp.status == .enabled ? .on : .off
        m.addItem(.separator())
        m.addItem(withTitle: t("Beenden", "Quit"), action: #selector(NSApplication.terminate), keyEquivalent: "q")
    }

    @objc private func anmeldung() {
        let s = SMAppService.mainApp
        do { if s.status == .enabled { try s.unregister() } else { try s.register() } } catch { NSAlert(error: error).runModal() }
    }

    @objc private func schickeSymbol(_ punkt: NSMenuItem) {
        guard let (name, sende) = punkt.representedObject as? (String, Geraete.Sendeaktion) else { return }
        // Nicht gleich hier öffnen: Solange das Fenster offen ist, stünde sonst die Hauptwarteschlange, und mit ihr alle Geräte
        sende { gut in RunLoop.main.perform { [self] in
            if gut {
                melde(t("Startsymbol geschickt", "Start Icon Sent"),
                      t("Auf „\(name)“: Einstellungen öffnen, oben „Profil geladen“ antippen, dann „Installieren“ und bestätigen. Danach liegt das Symbol „SessCue“ auf dem Home-Bildschirm; ein schon vorhandenes wird ersetzt.\n\nDas Profil legt nur dieses Symbol an. Das Gerät weist darauf hin, dass es nicht signiert ist.",
                        "On “\(name)”: open Settings, tap “Profile Downloaded” at the top, then tap “Install” and confirm. The “SessCue” icon then appears on the Home Screen; it replaces one that is already there.\n\nThe profile only adds this icon. The device points out that it is not signed."))
            } else {
                melde(t("Senden fehlgeschlagen", "Sending Failed"), t("„\(name)“: Kabel prüfen, Gerät entsperren und noch einmal versuchen.", "“\(name)”: check the cable, unlock the device, and try again."))
            }
        } }
    }

    private func melde(_ titel: String, _ text: String) {
        let a = NSAlert(); a.messageText = titel; a.informativeText = text; NSApp.activate(); a.runModal()
    }

    private static func bildschirmeAus() -> Bool {
        var ids = [CGDirectDisplayID](repeating: 0, count: 16), n: UInt32 = 0
        guard CGGetOnlineDisplayList(16, &ids, &n) == .success, n > 0 else { return true }
        return ids.prefix(Int(n)).allSatisfy { CGDisplayIsAsleep($0) != 0 }
    }
}

let programm = Programm()
NSApplication.shared.delegate = programm
NSApplication.shared.setActivationPolicy(.accessory)
NSApplication.shared.run()
