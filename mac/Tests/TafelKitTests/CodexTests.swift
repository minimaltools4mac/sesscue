import Foundation
import Testing
@testable import TafelKit

private let geladen = 1000.0, jetzt = 2000.0

private func sitzung(_ id: String = "c", name: String? = "Angebot", app: Bool = false, dateiZeit: Double? = nil, selbst: Bool = false, ende: (zeit: Double, fehler: Bool)? = nil) -> CodexSitzung {
    CodexSitzung(id: id, name: name, ordner: "/Users/max/Beispiel", app: app, geladen: geladen, zuletzt: 1500, dateiZeit: dateiZeit, selbst: selbst, ende: ende)
}

private func m(_ zeit: Double, _ ereignis: String, _ id: String = "c", quelle: String? = "codex") -> Meldung {
    Meldung(zeit: zeit, sitzung: id, ereignis: ereignis, quelle: quelle)
}

private func zustand(_ s: CodexSitzung, _ meldungen: [Meldung]) -> Zustand {
    baueZustand(liste: codexEintraege([s], meldungen: meldungen), meldungen: bereinigt(meldungen, codex: [s]), jetzt: jetzt, ort: { _ in "" })
}

private func karte(_ s: CodexSitzung, _ meldungen: [Meldung]) -> String {
    zustand(s, meldungen).sitzungen.first.map { [$0.gruppe, $0.grund].compactMap { $0 }.joined(separator: " ") } ?? "keine"
}

@Suite struct CodexTests {
    @Test func eintrag() throws {
        let e = try #require(codexEintraege([sitzung(app: true)], meldungen: []).first)
        #expect(e.sessionId == "c" && e.pid == nil && e.cwd == "/Users/max/Beispiel" && e.name == "Angebot" && e.status == "idle")
        #expect(e.startedAt == geladen * 1000 && e.zuletzt == 1500 && e.app && e.offen && e.werkzeug == "Codex")
    }

    @Test func ohneNameGiltDasProjektUndDasWerkzeugKommtAn() {
        let z = zustand(sitzung(name: nil), [m(1100, "Stop")])
        #expect(z.sitzungen[0].name == "Beispiel" && z.sitzungen[0].werkzeug == "Codex" && z.ton?.werkzeug == "Codex")
    }

    @Test func zustaende() {
        let u = m(1100, "UserPromptSubmit")
        #expect(karte(sitzung(), []) == "ruht")
        #expect(karte(sitzung(), [u]) == "arbeitet")
        #expect(karte(sitzung(), [u, m(1200, "Stop")]) == "dran fertig")
        #expect(karte(sitzung(), [u, m(1200, "Interrupt")]) == "ruht")
        #expect(karte(sitzung(), [u, m(1200, "PermissionRequest")]) == "dran freigabe")
        #expect(karte(sitzung(), [u, m(1200, "PermissionRequest"), m(1300, "Interrupt")]) == "ruht")
        // „gesehen“ schreibt die Tafel selbst, es ändert den Zustand nicht.
        #expect(karte(sitzung(), [u, m(1200, "gesehen", quelle: nil)]) == "arbeitet")
    }

    @Test func freigabeKlingeltWieBeiClaude() {
        let z = zustand(sitzung(), [m(1100, "UserPromptSubmit"), m(1200, "PermissionRequest")])
        #expect(z.sitzungen[0].anlass == 1200 && z.sitzungen[0].seit == 1200)
    }

    @Test func erteilteFreigabe() {
        let ms = [m(1100, "UserPromptSubmit"), m(1200, "PermissionRequest")]
        #expect(karte(sitzung(dateiZeit: 1202), ms) == "dran freigabe")
        #expect(karte(sitzung(dateiZeit: 1202.1), ms) == "arbeitet")
    }

    /// Bei einem Fehler schickt Codex kein `Stop`, beim Stopp-Knopf der App vielleicht kein `Interrupt`.
    @Test func endeOhneMeldung() {
        let frage = [m(1500, "UserPromptSubmit")]
        #expect(karte(sitzung(ende: (1600, false)), frage) == "ruht")
        #expect(karte(sitzung(ende: (1600, false)), frage + [m(1550, "PermissionRequest")]) == "ruht")
        #expect(karte(sitzung(ende: (1400, true)), frage) == "arbeitet")     // Ende der Runde davor
        let s = sitzung(ende: (1600, true))
        #expect(karte(s, frage) == "dran fehler")
        #expect(zustand(s, frage).sitzungen[0].anlass == 1600)
        #expect(karte(s, frage + [m(1700, "UserPromptSubmit")]) == "arbeitet")
        #expect(karte(sitzung(ende: (900, true)), []) == "ruht")            // vor dem Laden
    }

    @Test func codexGenehmigtSelbst() {
        let ms = [m(1100, "UserPromptSubmit"), m(1200, "PermissionRequest")]
        #expect(karte(sitzung(selbst: true), ms) == "arbeitet")
        #expect(bereinigt(ms, codex: [sitzung(selbst: true)]).map(\.ereignis) == ["UserPromptSubmit"])
    }

    @Test(arguments: ["UserPromptSubmit", "PermissionRequest", "Stop"])
    func nachNeustartDerAppZaehltAltesNicht(_ ereignis: String) {
        #expect(karte(sitzung(), [m(800, "UserPromptSubmit"), m(900, ereignis)]) == "ruht")
    }

    @Test func fremderHilfslaufEntfaellt() {
        let ms = [m(1100, "Stop"), m(1200, "Stop", "claude", quelle: nil), m(1300, "Stop", "hilfslauf")]
        #expect(bereinigt(ms, codex: [sitzung()]).map(\.zeit) == [1100, 1200])
        #expect(bereinigt(ms, codex: []).map(\.zeit) == [1200])
    }

    @Test func bereinigtMachtAusDerFreigabeEineNotification() {
        let b = bereinigt([m(1200, "PermissionRequest")], codex: [sitzung()])
        #expect(b.map(\.ereignis) == ["Notification"] && b[0].art == "permission_prompt" && b[0].zeit == 1200)
    }

    @Test func kuerzenBehaeltDenAbbruch() {
        let tag = 86400.0, ms = [m(0, "Interrupt"), m(tag, "UserPromptSubmit"), m(2 * tag, "Interrupt")]
        let kurz = kuerze(ms, jetzt: 20 * tag, behalten: ["c"])
        #expect(kurz.map(\.zeit) == [tag, 2 * tag])
        #expect(kuerze(ms, jetzt: 20 * tag, behalten: []).isEmpty)
    }
}
