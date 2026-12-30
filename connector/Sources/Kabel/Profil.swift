import Foundation
import Naht

/// Das Startsymbol auf dem neuen Weg (ab iOS 11, erprobt mit 16, 17 und 26): ein Profil mit genau einem Web-Clip, der `Seite.adresse` im Vollbild öffnet. Installiert wird es erst, wenn der Nutzer am Gerät zustimmt.
enum Profil {
    private static let kennung = "io.github.sesscue.connector.symbol"

    /// Kennung und UUIDs bleiben gleich, damit ein zweites Schicken dasselbe Profil meint. `bild`: PNG.
    static func daten(bild: Data) -> Data {
        let clip: [String: Any] = [
            "PayloadType": "com.apple.webClip.managed", "PayloadVersion": 1, "PayloadIdentifier": kennung + ".clip", "PayloadUUID": "BAB7C9F6-8E5B-4B0C-9C39-6D8B1F6A2E57",
            "PayloadDisplayName": "SessCue", "Label": "SessCue", "URL": Seite.adresse, "Icon": bild, "IsRemovable": true, "FullScreen": true]
        return alsPlist([
            "PayloadType": "Configuration", "PayloadVersion": 1, "PayloadIdentifier": kennung, "PayloadUUID": "4F0E2D7A-31C6-4D92-A5B8-C07E93D1B64F",
            "PayloadDisplayName": "SessCue", "PayloadOrganization": "SessCue", "PayloadRemovalDisallowed": false, "PayloadContent": [clip],
            "PayloadDescription": t("Legt das Symbol „SessCue“ auf den Home-Bildschirm. Sonst ändert es nichts.", "Adds the “SessCue” icon to the Home Screen. It changes nothing else.")])
    }

    /// Schickt das Profil über eine eigene kurze Verbindung. Wartet auf das Gerät, also nie auf der Hauptwarteschlange aufrufen.
    static func schicke(_ nummer: Int, serie: String, bild: Data) throws {
        guard let paar = try Usbmuxd.kopplung(serie) else { throw Fehler.keineKopplung }
        let anmeldung = try Lockdown(nummer)
        try anmeldung.sitzung(paar)
        let (rohr, verschluesselt) = try anmeldung.dienst("com.apple.mobile.MCInstall")
        if verschluesselt { try rohr.verschluessele(paar) }
        try rohr.sende(Zerleger.rahmen(alsPlist(["RequestType": "InstallProfile", "Payload": daten(bild: bild)])))
        var zerleger = Zerleger()
        let ende = zeit() + 15
        while zeit() < ende {
            guard let d = try zerleger.nimm(try rohr.lies(1)).first else { continue }
            let status = plist(d)["Status"] as? String
            if status == "Acknowledged" { return }
            throw Fehler.abgelehnt(status ?? "")
        }
        throw Fehler.zeit
    }
}
