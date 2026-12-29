import Foundation
import Testing
@testable import TafelKit

private let jetzt = 1_800_000_000.0
private let stunde = 3600.0

/// Alle Zeiten in Sekunden vor `jetzt`.
private func eintrag(_ id: String = "a", status: String = "idle", state: String? = nil, wartetAuf: String? = nil, offen: Bool = true,
                     geschlossen: Double? = nil, app: Bool = false, zuletzt: Double? = nil) -> ListenEintrag {
    var e = ListenEintrag(sessionId: id, pid: 1, cwd: "/Users/max/Beispiel", status: status, state: state, waitingFor: wartetAuf, startedAt: 1000)
    e.offen = offen; e.geschlossen = geschlossen.map { jetzt - $0 }; e.app = app; e.zuletzt = zuletzt.map { jetzt - $0 }
    return e
}

private func m(_ ereignis: String, vor: Double, _ id: String = "a", art: String? = nil) -> Meldung {
    Meldung(zeit: jetzt - vor, sitzung: id, ereignis: ereignis, art: art)
}

private func karten(_ liste: [ListenEintrag], _ meldungen: [Meldung], _ auswahl: TafelKit.Auswahl) -> [Zustand.Sitzung] {
    baueZustand(liste: liste, meldungen: meldungen, jetzt: jetzt, ort: { _ in "" }, auswahl: auswahl).sitzungen
}

private func aufDerTafel(_ e: ListenEintrag, _ meldungen: [Meldung] = [], _ auswahl: TafelKit.Auswahl = .offene) -> Bool {
    karten([e], meldungen, auswahl).first?.zugeklappt == false
}

@Suite struct AuswahlTests {
    @Test func regel1AlleZeigtAlles() {
        #expect(aufDerTafel(eintrag(offen: false, app: true), [], .alle))
        #expect(!karten([eintrag(offen: false)], [], .alle)[0].zugeklappt)
    }

    @Test(arguments: [TafelKit.Auswahl.offene, .tag])
    func regel2ArbeitetUndFreigabeImmer(_ art: TafelKit.Auswahl) {
        #expect(aufDerTafel(eintrag(status: "busy", offen: false, geschlossen: 5), [], art))
        #expect(aufDerTafel(eintrag(status: "waiting", wartetAuf: "permission prompt", offen: false, geschlossen: 5),
                            [m("Notification", vor: 30 * stunde, art: "permission_prompt")], art))
    }

    @Test func regel3VierundzwanzigStunden() {
        #expect(aufDerTafel(eintrag(offen: false), [m("Stop", vor: 24 * stunde)], .tag))
        #expect(!aufDerTafel(eintrag(), [m("Stop", vor: 24 * stunde + 1)], .tag))
        #expect(aufDerTafel(eintrag(zuletzt: stunde), [m("Stop", vor: 30 * stunde)], .tag))
        #expect(aufDerTafel(eintrag(zuletzt: 30 * stunde), [m("UserPromptSubmit", vor: stunde)], .tag))
        #expect(!aufDerTafel(eintrag(), [], .tag))
        // Antippen und Erinnerungen sind keine Arbeit.
        #expect(!aufDerTafel(eintrag(), [m("Stop", vor: 30 * stunde), m("gesehen", vor: 9), m("Notification", vor: 8, art: "idle_prompt")], .tag))
    }

    @Test func regel3GiltFuerDieAppAuchBeiOffene() {
        #expect(aufDerTafel(eintrag(app: true, zuletzt: stunde)))
        #expect(!aufDerTafel(eintrag(app: true, zuletzt: 25 * stunde)))
    }

    @Test func regel4Offene() {
        #expect(aufDerTafel(eintrag(), [m("Stop", vor: 90 * stunde)]))
        #expect(!aufDerTafel(eintrag(offen: false, geschlossen: 5), [m("Stop", vor: 60), m("gesehen", vor: 50)]))
    }

    @Test func geschlossenMitOffenerFrageIstZugeklapptUndStill() {
        let s = karten([eintrag(status: "waiting", wartetAuf: "input needed", offen: false, geschlossen: 5)], [m("Stop", vor: 60)], .offene)[0]
        #expect(s.zugeklappt && s.gruppe == "dran" && s.anlass == nil)
    }

    @Test func antwortKurzNachDemSchliessenMeldetSich() {
        let s = karten([eintrag(offen: false, geschlossen: 5)], [m("UserPromptSubmit", vor: 60), m("Stop", vor: 3)], .offene)[0]
        #expect(!s.zugeklappt && s.grund == "fertig" && s.anlass == jetzt - 3)
    }

    @Test func geschlosseneBleibtNachDemErstenAntippenNochDreiSekunden() {
        let e = eintrag(status: "waiting", wartetAuf: "input needed", offen: false, geschlossen: 100), stop = m("Stop", vor: 60)
        #expect(aufDerTafel(e, [stop, m("gesehen", vor: 3)]))
        #expect(!aufDerTafel(e, [stop, m("gesehen", vor: 3.1)]))
        // Erneutes Antippen holt sie nicht wieder hoch, eine neue Meldung schon.
        #expect(!aufDerTafel(e, [stop, m("gesehen", vor: 50), m("gesehen", vor: 1)]))
        #expect(aufDerTafel(e, [stop, m("gesehen", vor: 50), m("Stop", vor: 10)]))
    }

    @Test func antippenHoltEineZugeklappteNichtHoch() {
        let s = karten([eintrag(offen: false, geschlossen: 5)], [m("Stop", vor: 60), m("gesehen", vor: 1)], .offene)[0]
        #expect(s.zugeklappt && s.getippt)
    }

    @Test func zugeklappteStehenAmEnde() {
        let liste = [eintrag("zu", status: "waiting", wartetAuf: "input needed", offen: false, geschlossen: 5), eintrag("ruht")]
        let s = karten(liste, [m("Stop", vor: 60, "zu"), m("Stop", vor: 9000, "ruht"), m("gesehen", vor: 8000, "ruht")], .offene)
        #expect(s.map(\.id) == ["ruht", "zu"])
    }

    @Test func zeitschaltuhrIstKeineArbeit() {
        let e = eintrag(state: "working")
        #expect(karten([e], [m("UserPromptSubmit", vor: 60), m("Stop", vor: 10)], .alle)[0].grund == "fertig")
        #expect(karten([e], [], .alle)[0].gruppe == "ruht")
        #expect(karten([eintrag(status: "busy", state: "working")], [m("Stop", vor: 10)], .alle)[0].gruppe == "arbeitet")
    }

    @Test func neueFelderKommenNichtAusDerListe() throws {
        let e = try JSONDecoder().decode(ListenEintrag.self, from: Data(#"{"sessionId":"a","offen":false,"app":true,"zuletzt":5,"werkzeug":"x"}"#.utf8))
        #expect(e.offen && !e.app && e.zuletzt == nil && e.geschlossen == nil && e.werkzeug == nil)
    }
}
