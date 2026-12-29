import Foundation
import Testing
@testable import TafelKit

private func ansage(_ k: [Zustand.Sitzung]) -> String { TafelKit.ansage(k, deutsch: true) }

private func e(_ status: String?, _ wartet: String? = nil, state: String? = nil) -> ListenEintrag {
    ListenEintrag(sessionId: "a", pid: 1, cwd: "/x/Film", status: status, state: state, waitingFor: wartet, startedAt: 1000)
}
private func m(_ t: Double, _ ereignis: String, _ art: String? = nil, _ helfer: [String]? = nil) -> Meldung {
    Meldung(zeit: t, sitzung: "a", ereignis: ereignis, art: art, helfer: helfer)
}
private struct S { var t: Double, l: ListenEintrag?, fehler: String?, lage: Klingelregel.Lage
    init(_ t: Double, _ l: ListenEintrag?, _ lage: Klingelregel.Lage = .frei, fehler: String? = nil) { self.t = t; self.l = l; self.lage = lage; self.fehler = fehler } }

/// Spielt einen Ablauf durch und gibt die Zeiten zurück, zu denen es klingelt.
private func klingelt(ab start: Double = 0, _ meldungen: [Meldung], _ schritte: [S]) -> [Double] {
    var regel = Klingelregel(start: start)
    return schritte.filter { s in
        let z = baueZustand(liste: s.l.map { [$0] } ?? [], meldungen: meldungen.filter { $0.zeit <= s.t }, jetzt: s.t, ort: { _ in "" }, fehler: s.fehler)
        return !regel.pruefe(z, s.lage).isEmpty
    }.map(\.t)
}
private let W = "permission prompt", U = "UserPromptSubmit", N = "Notification", PP = "permission_prompt", I = "idle_prompt"

@Suite struct Klingeln {
    @Test func antwortGenauEinmal() {
        let a = [m(100, U), m(110, "Stop"), m(172, N, I)]
        #expect(klingelt(a, [S(110, e("busy")), S(115, e("idle")), S(120, e("idle")), S(172, e("idle"))]) == [110])
        #expect(klingelt(a, [S(110, e("idle", state: "blocked")), S(111, e("busy", state: "working")), S(115, e("busy", state: "blocked")), S(172, e("busy", state: "blocked"))]) == [110])
        #expect(klingelt([m(100, U), m(110, "StopFailure"), m(172, N, I)], [S(110, e("busy")), S(115, e("idle")), S(172, e("idle"))]) == [115])
        #expect(klingelt([m(100, U), m(110, "Stop", nil, ["subagent"]), m(160, "Stop", nil, [])], [S(110, e("busy")), S(150, e("busy")), S(165, e("idle"))]) == [165])
    }
    @Test func freigaben() {
        #expect(klingelt([m(100, U), m(116, N, PP), m(146, N, PP)],
                         [S(111, e("waiting", W)), S(116, e("waiting", W)), S(126, e("busy")), S(141, e("waiting", W)), S(146, e("waiting", W)), S(151, e("waiting", W))]) == [116, 146])
        #expect(klingelt([m(100, U), m(114, "Stop")], [S(111, e("waiting", W)), S(114, e("idle")), S(119, e("idle"))]) == [114])
        #expect(klingelt([m(100, U), m(110, "Stop", nil, ["shell"]), m(206, N, PP)], [S(110, e("idle")), S(200, e("waiting", W)), S(206, e("waiting", W))]) == [110, 206])
    }
    @Test func programmstart() {
        #expect(klingelt(ab: 60, [m(50, "Stop")], [S(61, nil, fehler: "x"), S(66, e("idle"))]) == [])
        #expect(klingelt(ab: 108, [m(100, U), m(106, N, PP)], [S(109, e("waiting", W)), S(114, e("waiting", W))]) == [])
        #expect(klingelt(ab: 103, [m(100, U), m(106, N, PP)], [S(104, e("waiting", W)), S(106, e("waiting", W))]) == [106])
    }
    @Test func mikrofon() {
        let a = [m(100, U), m(110, "Stop")]
        #expect(klingelt(a, [S(110, e("idle"), .mikrofon), S(115, e("idle"), .mikrofon), S(120, e("idle")), S(125, e("idle"))]) == [120])
        #expect(klingelt(a + [m(112, "gesehen")], [S(110, e("idle"), .mikrofon), S(113, e("idle"))]) == [])
        #expect(klingelt(a + [m(118, U)], [S(110, e("idle"), .mikrofon), S(118, e("busy"))]) == [])
    }
    @Test func stummGiltAlsGeklingelt() {
        #expect(klingelt([m(100, U), m(110, "Stop"), m(130, U), m(140, "Stop")], [S(110, e("idle"), .stumm), S(120, e("idle")), S(140, e("idle"))]) == [140])
    }
    @Test func zweimalOffenKlingeltEinmal() {
        var regel = Klingelregel(start: 0)
        #expect(regel.pruefe(baueZustand(liste: [e("idle"), e("idle")], meldungen: [m(110, "Stop")], jetzt: 111, ort: { _ in "" }), .frei).count == 1)
    }
    @Test func wortlaut() {
        func k(_ p: String, _ grund: String, _ satz: String? = nil) -> Zustand.Sitzung {
            .init(id: p, projekt: p, name: p, ort: "", gruppe: "dran", grund: grund, seit: nil, getippt: false, offen: false, satz: satz)
        }
        #expect(TafelKit.ansage([k("Film", "antwort", "Which voice?")], deutsch: false) == "Film asks: Which voice?")
        #expect(TafelKit.ansage([k("Film", "freigabe")], deutsch: false) == "Film needs your approval.")
        #expect(TafelKit.ansage([k("Film", "fertig"), k("Umzug", "fertig")], deutsch: false) == "Two sessions are waiting: Film and Umzug.")
        #expect(ansage([k("Film", "antwort", "Welche Stimme?")]) == "Film fragt: Welche Stimme?")
        #expect(ansage([k("a[[slnc 9]]b", "fertig", "Mit [[ -f x ]] geht es.")]) == "a slnc 9 b: Mit   -f x   geht es.")
        #expect(ansage([k("Web-Shop", "fertig", "Alles läuft.")]) == "Web Shop: Alles läuft.")
        #expect([k("Film", "fertig"), k("Film", "freigabe"), k("Film", "antwort"), k("Film", "fehler")].map { ansage([$0]) }
            == ["Film ist fertig.", "Film möchte eine Freigabe.", "Film wartet auf Ihre Antwort.", "Film ist mit einem Fehler abgebrochen."])
        #expect(ansage([k("Film", "fertig"), k("Umzug", "fertig"), k("Rechnungen", "fertig")]) == "Drei Sitzungen warten: Film, Umzug und Rechnungen.")
        #expect(ansage([k("Film", "fertig"), k("Film", "fertig")]) == "Zwei Sitzungen warten: Film.")
    }
}

@Suite struct Saetze {
    @Test(arguments: [
        ("**Fertig ist es.** Alles läuft.\n\n**Das müssen Sie entscheiden:** Soll ich die Dateien jetzt löschen?", "Soll ich die Dateien jetzt löschen?"),
        ("Zwei Wege.\n\nWelche Farbe wollen Sie: Blau oder Pink?", "Welche Farbe wollen Sie: Blau oder Pink?"),
        ("I found the cause in `auth.ts`. All 42 tests pass.\n\nThe same mistake exists in `session.ts`. Want me to fix it there too?", "Want me to fix it there too?"),
        ("Erledigt. Die drei Rechnungen liegen im Ordner `Belege`. Mehr war nicht.", "Erledigt. Die drei Rechnungen liegen im Ordner Belege."),
        ("## Ergebnis\n\nDer Build läuft wieder. Ursache war ein Paket:\n\n```\nnpm ERR! was?\n```\n", "Der Build läuft wieder."),
        ("Das gilt z. B. Anfang Januar und am 28. Dezember. Danach nicht.", "Das gilt z. B. Anfang Januar und am 28. Dezember."),
        ("Die Prüfungen sind durch:\n\n| a | b? |\n|---|---|\n", "Die Prüfungen sind durch."),
        ("Er sagte „Geht das?“ Danach war Ruhe.\n\nEins.\n\nZwei.\n\nDrei.", "Er sagte „Geht das?“"),
        ("Siehe [Anleitung](https://example.org/a?b=1). Fertig.\nresult: egal?", "Siehe Anleitung."),
        ("Die Anzeige passt sich an. Mehr nicht.", "Die Anzeige passt sich an."),
        ("Das geht z.B. Montag. Danach nicht.", "Das geht z.B. Montag."),
        ("Kurz", "Kurz"),
    ])
    func regel(_ antwort: String, _ erwartet: String) { #expect(satz(aus: antwort) == erwartet) }

    @Test func randfaelle() {
        #expect(satz(aus: "") == nil)
        #expect(satz(aus: "```\nnur Code\n```") == nil)
        #expect(satz(aus: String(repeating: "Wort ", count: 200))!.count == 300)
    }
    @Test func nurAnDerRichtigenKarte() {
        func karte(_ status: String, _ wartet: String?, _ ms: [Meldung], zeit: Double, _ text: String) -> Zustand.Sitzung {
            baueZustand(liste: [e(status, wartet)], meldungen: ms, jetzt: 300, ort: { _ in "" }, saetze: ["a": (zeit, text)]).sitzungen[0]
        }
        let stop = [m(100, U), m(110, "Stop")]
        #expect(karte("idle", nil, stop, zeit: 110, "Fertig.").satz == "Fertig.")
        #expect(karte("idle", nil, stop, zeit: 110, "Fertig.").grund == "fertig")
        #expect(karte("idle", nil, stop, zeit: 110, "Und nun?").grund == "antwort")
        #expect(karte("idle", nil, stop, zeit: 90, "Alt.").satz == nil)
        #expect(karte("waiting", W, stop, zeit: 110, "Alt.").satz == nil)
        #expect(karte("idle", nil, stop + [m(200, "gesehen")], zeit: 110, "Und nun?").gruppe == "ruht")
    }
}
