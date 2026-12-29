import Foundation
import Naht

/// Der Befehl `show page.html`: ein Programm am Anschluss für Skripte.
public enum Zeige {
    public static func lauf(datei: String, pfad: String) -> Never {
        guard let html = try? String(contentsOfFile: datei, encoding: .utf8) else {
            ende(t("Die Datei lässt sich nicht lesen: \(datei)", "Can’t read the file: \(datei)"))
        }
        let seite = try! JSONSerialization.data(withJSONObject: ["type": "page", "html": html], options: .withoutEscapingSlashes)
        guard seite.count <= Sockel.hoechstens else { ende(t("Die Seite ist größer als 1 MB.", "The page is larger than 1 MB.")) }
        let laeuftNicht = t("SessCue Connector läuft nicht.", "SessCue Connector is not running.")
        let beendet = t("SessCue Connector wurde beendet.", "SessCue Connector has quit.")
        guard let s = Sockel.verbinde(pfad) else { ende(laeuftNicht) }
        Sockel.frist(s, SO_RCVTIMEO, 3)
        guard let h = Sockel.nachricht(s)?.inhalt, h["type"] as? String == "hello", h["app"] as? String == "sesscue-connector", h["format"] as? Int == 1 else { ende(laeuftNicht) }
        Sockel.frist(s, SO_RCVTIMEO, 0)
        guard Sockel.sende(s, seite) else { ende(beendet) }

        // Endet die Eingabe, endet nur dieser Thread; die Seite bleibt stehen.
        Thread.detachNewThread {
            while let zeile = readLine() {
                if zeile.trimmingCharacters(in: .whitespaces).isEmpty { continue }
                let d = Data("{\"type\":\"state\",\"state\":\(zeile)}".utf8)
                // Erst die Zeile allein prüfen: Sonst könnte sie weitere Felder in die Nachricht schmuggeln.
                guard (try? JSONSerialization.jsonObject(with: Data(zeile.utf8), options: .fragmentsAllowed)) != nil, d.count <= Sockel.hoechstens else {
                    melde(t("Zeile übergangen: kein gültiges JSON oder größer als 1 MB.", "Line skipped: not valid JSON or larger than 1 MB."))
                    continue
                }
                if !Sockel.sende(s, d) { ende(beendet) }
            }
        }
        while let n = Sockel.nachricht(s) {
            // Zeilenumbrüche können in gültigem JSON nur Leerraum sein.
            print(String(decoding: n.roh, as: UTF8.self).replacingOccurrences(of: "\r", with: " ").replacingOccurrences(of: "\n", with: " "))
            fflush(stdout)
        }
        ende(beendet)
    }

    private static func melde(_ satz: String) { FileHandle.standardError.write(Data((satz + "\n").utf8)) }
    private static func ende(_ satz: String) -> Never { melde(satz); exit(1) }
}
