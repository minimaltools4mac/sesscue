# Was die Tafel-Seite bekommt und meldet

`tafel.html` zeigt SessCue im eigenen Fenster am Mac und über den Connector auf iPad oder iPhone. Was für jede Seite gilt, steht in `../connector/README.de.md`.

Sie bekommt den Zustand über `window.show(zustand)` und meldet `{"art":"tipp","id":"<Sitzungskennung>"}` (Karte oder Zeile angetippt), am Mac dazu
`{"art":"menue","id":"…"}` (Rechtsklick) und `{"art":"einstellungen"}` (Zahnrad, sichtbar mit `window.mac = true`).

## Zustand (mindestens alle 5 Sekunden)
```json
{ "format": 1, "zeit": 1798475600, "uhr": "16:52", "fehler": null,
  "ton": { "projekt": "Beispiel", "name": "Angebot schreiben", "uhr": "16:51", "werkzeug": "Claude" },
  "sitzungen": [
    { "id": "…", "projekt": "Beispiel", "name": "Angebot schreiben", "ort": "VS Code",
      "gruppe": "dran", "grund": "freigabe", "seit": 1798475557, "getippt": false, "offen": false, "satz": null, "anlass": 1798475557.3,
      "zugeklappt": false, "werkzeug": "Claude" } ] }
```
- `gruppe`: `dran` · `arbeitet` · `ruht`. `grund` nur bei `dran`: `freigabe` · `antwort` · `fehler` · `fertig`.
- `zugeklappt`: `true` = zählt nirgends mit und steckt nur in der Zeile „weitere Sitzungen“ unter der rechten Spalte; Antippen zeigt die Namen, je Gerät und ohne Speichern.
- `werkzeug` (bei jeder Sitzung und bei `ton`): `"Claude"`, `"Codex"`, fehlt oder `null`. Die Seite zeigt das Wort farbig vor dem Sitzungsnamen; bei `ton` zeigt sie es nicht.
- `offen`: nur bei `ruht`: fertig und angetippt, aber noch ohne Antwort, höchstens 3 Stunden lang ab dem Antippen.
- `satz`: worum es geht, wörtlich aus der letzten Antwort, höchstens 300 Zeichen; fehlt oft. `anlass` braucht nur das Mac-Programm (Klingeln).
- `seit`: Sekunden seit 1970 oder `null` (dann keine Zeitangabe). Die aktuelle Zeit steht in `zeit` (Sekunden, Uhr des Macs), damit die Uhr des iPads egal ist.
- `sitzungen` ist fertig sortiert. `fehler`: Text für den Nutzer oder `null`. `ton` kann `null` sein, `ton.name` auch.
