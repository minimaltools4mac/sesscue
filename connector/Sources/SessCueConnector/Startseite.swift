import Naht

/// Seite, die als Symbol auf den Home-Bildschirm kommt (alter Weg, bis iOS 10). Vom Symbol gestartet wartet sie auf den Mac, in Safari erklärt sie die vier Schritte.
enum Startseite {
    private static let bild = "iVBORw0KGgoAAAANSUhEUgAAAJgAAACYCAIAAACXoLd2AAABOElEQVR42u3bMQ2AQBREwdNARUlODj0N1jCBhDNFDR5+cQmbSZ6CnXrbsnYF1EwAUiAFUiBBCqRACiRIgRRIgRRIkAIpkAIJUiAFUiBBCqRACqRAghRI/QTyvTcVAgkSJEiQIAUSJEiQIEEKJEiQIEGCBAlSIEGCBAkSpECCBAkSJEiBBAkSJEiQIHMh5fshkAIJUiAFUpMg9+tRIZAgQYIECVIgQYIECRKkQIIECRIkSJAgBRIkSJAgQQokSJAgQYIUSJAgQYIECTIXUr4fAimQIAVSIDUJ8hinCoEECRIkSJACCRIkSJAgBRIkSJAgQYIEKZAgQYIECVIgQYIECRKkQIIECRIkSJC5kPL9EEiBBCmQAimQIAVSIAUSpEAKpEAKJEiBFEiBBCmQAimQAglSIAVSIKP7AB/oNGrZBHnmAAAAAElFTkSuQmCC"
    static var html: String {
        let schritte = [t("Oben in der Leiste auf das <b>Teilen-Symbol</b> tippen (Viereck mit Pfeil nach oben)", "Tap the <b>Share icon</b> in the bar at the top (square with an arrow pointing up)"),
                        t("<b>„Zum Home-Bildschirm“</b> antippen", "Tap <b>“Add to Home Screen”</b>"),
                        t("Rechts oben <b>„Hinzufügen“</b> antippen", "Tap <b>“Add”</b> at the top right"),
                        t("Auf dem Home-Bildschirm das neue Symbol <b>„SessCue“</b> antippen", "On the Home Screen, tap the new <b>“SessCue”</b> icon")]
        let warten = "<h1>\(t("Verbinde mit dem Mac …", "Connecting to the Mac…"))</h1><p>\(t("Gleich erscheint die Anzeige.", "The display will appear in a moment."))</p>"
        let anleitung = "<h1>\(t("Startsymbol anlegen", "Add the Icon"))</h1><ol>" + schritte.map { "<li>\($0)</li>" }.joined() + "</ol>"
        return """
        <!doctype html><html><head><meta charset="utf-8"><title>SessCue</title><meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
        <meta name="apple-mobile-web-app-capable" content="yes"><meta name="apple-mobile-web-app-status-bar-style" content="black"><meta name="apple-mobile-web-app-title" content="SessCue">
        <link rel="apple-touch-icon" href="data:image/png;base64,\(bild)"><style>body{margin:0;background:#0b0d10;color:#f2f4f7;font:28px/1.5 -apple-system,Helvetica;padding:50px 60px}h1{font-size:42px;margin:0 0 24px;color:#ffb020}li{margin-bottom:14px}</style></head>
        <body><script>document.write(navigator.standalone?\(jsText(warten)):\(jsText(anleitung)))</script></body></html>
        """
    }
}
