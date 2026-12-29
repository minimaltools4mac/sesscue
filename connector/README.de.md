# SessCue Connector

**SessCue Connector macht aus einem alten iPad oder iPhone eine kleine Anzeige für Ihren Mac, nur über das Ladekabel.** Zusammen mit
[SessCue](../README.de.md) steht dort, welche Ihrer Claude- und Codex-Sitzungen auf Sie wartet. Sie tippen auf eine Karte, und am Mac kommt das
richtige Fenster nach vorn.

Sie brauchen dafür kein WLAN, keinen Apple Account auf dem Gerät und keine App aus dem App Store. Auch andere Programme können darauf etwas
zeigen, siehe [Für Programmierer](#für-programmierer).

[English version](README.md)

## Welche Geräte gehen?

| System auf dem Gerät | Ausprobiert mit | Start |
|---|---|---|
| **iOS 9** | iPad (3. Generation), iOS 9.3.6 | eigenes Symbol auf dem Home-Bildschirm, füllt den ganzen Bildschirm |
| **iOS 16, iPadOS 16** | iPhone 8, iOS 16.1.2 | in Safari |
| **iOS 17, iPadOS 17** | iPad (6. Generation), iPadOS 17.7.12 | in Safari |

Die Zahl finden Sie auf dem Gerät unter **Einstellungen** → **Allgemein** → **Info**, bei „Version“, „iOS-Version“ oder
„iPadOS-Version“. Bei anderen Systemen sagt der Connector „noch nicht erprobt mit System …“ und tut nichts.

Ihr Mac braucht einen Apple-Chip und macOS 26 oder höher, wie bei [SessCue](../README.de.md#läuft-das-auf-meinem-mac). Das Kabel muss Daten
übertragen können. Manche billigen Kabel laden nur.

**Nehmen Sie am besten ein altes Gerät, das Sie nicht mehr mit sich herumtragen.** Sie schalten darauf gleich den „Web-Inspektor“ ein. Damit darf
ein Mac, dem das Gerät vertraut, über das Kabel in Safari hineinsehen, und genau diesen Weg benutzt der Connector.

## Installieren

Installieren Sie zuerst [SessCue](../README.de.md) und lassen Sie es geöffnet. Es liefert, was auf dem Gerät erscheint.

1. Laden Sie [**SessCue Connector**](https://github.com/minimaltools4mac/sesscue/releases/latest/download/SessCue-Connector.dmg) herunter und
   klicken Sie im Ordner **Downloads** doppelt auf **SessCue-Connector.dmg**.
2. Ziehen Sie SessCue Connector in dem kleinen Fenster auf den Ordner **Applications**. So heißt hier der Ordner „Programme“.
3. Öffnen Sie im Finder den Ordner **Programme** und klicken Sie doppelt auf SessCue Connector. Ihr Mac hält auch dieses Programm beim ersten Mal
   an, weil wir es nicht bei Apple zur Prüfung eingereicht haben. Klicken Sie in der Warnung auf **Fertig**, nicht auf den
   blauen Knopf. Öffnen Sie dann **Systemeinstellungen** → **Datenschutz & Sicherheit** und klicken Sie ganz unten auf **Dennoch öffnen**
   ([ausführlich hier](../README.de.md#installieren), Schritt 3 und 4).

Es öffnet sich kein Fenster. Sie finden den Connector ganz oben am Bildschirm, rechts in der Zeile mit der Uhr: als kleines iPad. Klicken Sie
darauf. Im Menü steht zu jedem angesteckten Gerät, was als Nächstes zu tun ist.

## Das Gerät vorbereiten (jedes Gerät einmal)

1. **Anstecken und vertrauen.** Verbinden Sie das Gerät mit dem Mac und entsperren Sie es. Fragt es „Diesem Computer vertrauen?“, tippen Sie auf
   **Vertrauen** und geben den Code des Geräts ein. Fragt es nicht, öffnen Sie am Mac den Finder, klicken
   links in der Liste auf das Gerät und bestätigen dort und auf dem Gerät **Vertrauen**. Steht das Gerät nicht in der Liste, nehmen Sie ein anderes
   Kabel.
2. **Web-Inspektor einschalten.** Tippen Sie auf dem Gerät auf **Einstellungen** → **Safari** → **Erweitert** und schalten Sie **Web-Inspektor**
   ein. Auf manchen Geräten heißt der Schalter **Webinformationen**.
3. **Nicht mehr von selbst sperren.** Tippen Sie auf **Einstellungen** → **Anzeige & Helligkeit** → **Automatische Sperre** → **Nie**. Merken
   Sie sich, was dort vorher eingestellt war. Bei iOS 9 steht **Automatische Sperre** unter **Allgemein**.

## Die Anzeige starten

### iOS und iPadOS 16 oder 17

1. Öffnen Sie auf dem Gerät **Safari** und dann einen **neuen Tab**.
2. Tippen Sie in die Adresszeile genau `data:,sesscue`, also mit Doppelpunkt und Komma, ohne Leerzeichen und alles klein. Doppelpunkt
   und Komma finden Sie mit der Taste **123**. Tippen Sie dann auf **Öffnen**. Es erscheint eine leere Seite, auf der nur „sesscue“ steht.
3. Nach wenigen Sekunden erscheint die Anzeige. Lassen Sie diesen Tab offen. Beim nächsten Anstecken entsperren Sie das Gerät und holen in Safari
   diesen Tab nach vorn.

**Warum diese seltsame Adresse?** Sie öffnet eine Seite, die nur auf Ihrem Gerät entsteht und die Safari von allen Webseiten abschottet. Der
Connector schreibt nur dorthin. So kann keine fremde Webseite mitlesen.

### iOS 9

1. Öffnen Sie auf dem iPad **Safari** und tippen Sie in die Adresszeile genau `about:blank`, mit Doppelpunkt, ohne Leerzeichen und alles klein. Den
   Doppelpunkt finden Sie mit der Taste **.?123**. Tippen Sie dann auf **Öffnen**. Die Seite ist kurz leer, dann stehen dort vier Schritte.
2. Folgen Sie den vier Schritten. Im Feld für den Namen muss dabei „SessCue“ stehen. Danach liegt auf dem Home-Bildschirm das Symbol **SessCue**.
3. Tippen Sie das Symbol an, und die Anzeige erscheint. Von nun an genügt immer dieses Symbol.

## Gut zu wissen

- **Mehrere Anzeigen:** Schicken mehrere Programme etwas auf das Gerät, wischen Sie mit einem Finger nach links oder rechts zur nächsten Anzeige.
  Beginnen Sie mitten auf dem Bildschirm, am Rand blättert Safari womöglich selbst.
- **Mehrere Geräte:** Sie können alle gleichzeitig anstecken. Jedes merkt sich, wohin Sie dort gewischt haben: So zeigt das iPad Ihre Sitzungen und das iPhone
  etwas anderes. Nach einem Neustart des Connectors wischen Sie einmal neu.
- **Dunkel mit dem Mac:** Schalten sich die Bildschirme Ihres Mac aus, wird auch das Gerät schwarz.
- **Strom:** Manche USB-Anschlüsse liefern so wenig Strom, dass der Akku trotz Kabel langsam leer wird. Stecken Sie das Gerät dann direkt am Mac an.
- **Startet von selbst:** Haben Sie den Connector einmal geöffnet, startet SessCue ihn künftig mit und beendet ihn auch wieder. Möchten Sie das nicht,
  schalten Sie in den Einstellungen von SessCue **Tafel auf iPad oder iPhone zeigen** aus. Benutzen Sie den Connector ohne SessCue, klicken Sie oben auf
  das kleine iPad und dann auf **Bei der Anmeldung starten**.

## Wenn etwas nicht klappt

- **„Kein iPad oder iPhone am Kabel“, obwohl eins steckt:** Ziehen Sie das Kabel ab und stecken Sie es wieder an. macOS verliert manchmal ein Gerät,
  wenn man ein anderes abzieht. Hilft das nicht, nehmen Sie ein anderes Kabel.
- **„Keine Verbindung zum Mac“ auf dem Gerät:** Läuft der Connector noch? Steckt das Kabel? Die Anzeige kommt von selbst zurück.
- **„Kein Programm verbunden“:** Öffnen Sie am Mac SessCue. Ist in seinen Einstellungen **Tafel auf iPad oder iPhone zeigen** eingeschaltet?
- **„Safari kann die Seite nicht öffnen“ oder es erscheint eine Suche:** In der Adresse fehlt der Doppelpunkt oder das Komma, oder es steht ein
  Leerzeichen darin. Tippen Sie sie noch einmal.
- **Es bleibt bei „Verbinde mit dem Mac …“:** Drücken Sie die Home-Taste und tippen Sie noch einmal auf das Symbol.
- **Es bleibt bei der leeren Seite mit „sesscue“:** Vergleichen Sie die Adresse in Safari Zeichen für Zeichen: `data:,sesscue`. Sehen Sie dann am Mac im
  Menü des Connectors nach, was dort steht.

## Entfernen

1. Schalten Sie auf dem Gerät den Web-Inspektor wieder aus: **Einstellungen** → **Safari** → **Erweitert**. Stellen Sie unter
   **Anzeige & Helligkeit** (bei iOS 9 unter **Allgemein**) auch die automatische Sperre wieder ein, zum Beispiel auf zwei Minuten. Schließen Sie den
   Tab. Bei iOS 9 halten Sie das Symbol gedrückt, bis es wackelt, und tippen auf das ×.
2. Klicken Sie am Mac oben auf das kleine iPad. Steht vor *Bei der Anmeldung starten* ein Haken, klicken Sie darauf. Öffnen Sie das Menü noch einmal
   und klicken Sie auf **Beenden**.
3. Ziehen Sie SessCue Connector aus dem Ordner „Programme“ in den Papierkorb.

Zurück bleibt der kleine Ordner `~/Library/Application Support/SessCue Connector`. Er stört nicht.

## Selbst etwas bauen

Ein altes iPad am Ladekabel kann mehr als Sitzungen zeigen: Tasten für den Mac, Messwerte, eine Uhr, was Sie gerade brauchen. Programmieren müssen Sie
dafür nicht. Sagen Sie Claude Code oder Codex:

```
Hol dir github.com/minimaltools4mac/sesscue, lies dort zuerst AGENTS.md und bau mir damit etwas für mein altes iPad.
Frag mich, welches Gerät ich habe, was es zeigen und was eine Berührung auslösen soll.
```

Die Datei [AGENTS.md](../AGENTS.md) (auf Englisch) ist für die beiden geschrieben. Darin steht, wie eine Seite auf das Gerät kommt, wie man sie prüft und worauf zu achten ist. Auf Ihrem Gerät
läuft ein System, das oben nicht in der Tabelle steht? Auch daran können sie den Connector anpassen.

<p align="center"><img src="../bilder/beispiel-touchfeld.png" width="435" alt="Acht farbige Tasten, die Programme öffnen und den Mac stumm schalten, darüber Uhrzeit, Prozessor und Akku"> <img src="../bilder/beispiel-mac.png" width="435" alt="Prozessor, Kerne, Netz, Speicher und Akku des Mac"></p>

Zwei Versuche nur mit diesem Projekt und einem einzigen Auftrag, auf einem iPad der 3. Generation: Die Tasten links hat Claude Code in sechs Minuten gebaut, die Messwerte
rechts Codex in knapp neun (hier mit Beispielwerten). Es sind Beispiele, sie gehören nicht zum Download. Ihres sieht so aus, wie Sie es sich wünschen.

## Für Programmierer

Jedes Programm auf dem Mac kann eine Seite auf das Gerät bringen und erfährt, wenn jemand sie antippt.

**Ausprobieren im Terminal.** Speichern Sie diese Seite als `seite.html`:

```html
<h1 id="t">–</h1><button id="k">OK</button>
<script>
window.show = function (s) { document.getElementById('t').textContent = s.text; };
document.getElementById('k').addEventListener('click', function () {
  window.webkit.messageHandlers.connector.postMessage({clicked: true}); });
</script>
```

Der Connector muss laufen. Dann:

```
"/Applications/SessCue Connector.app/Contents/MacOS/SessCueConnector" show seite.html
```

Geben Sie danach `{"text":"Hallo"}` ein: Jede Zeile JSON geht an `window.show(…)` der Seite, anderes wird übergangen. Was die Seite meldet, kommt Zeile für
Zeile heraus. Ende mit Strg-C.

**Aus einem Programm:** Verbinden Sie sich mit dem Unix-Socket `~/Library/Application Support/SessCue Connector/socket`. Jede Nachricht besteht aus
4 Byte Länge (big endian, ohne die 4 Byte selbst) und JSON in UTF-8, höchstens 1 048 576 Byte. Bei Größerem oder Unlesbarem schließt der Connector
die Verbindung, unbekannte `type` übergeht er.

| Richtung | Nachricht | Bedeutung |
|---|---|---|
| Connector → Programm | `{"type":"hello","app":"sesscue-connector","format":1}` | kommt sofort nach dem Verbinden, auch ohne Gerät |
| Programm → Connector | `{"type":"page","html":"…"}` | ganze Seite, eine Datei ohne Nachladen; später jederzeit neu |
| Programm → Connector | `{"type":"state","state":…}` | beliebiges JSON, geht an `window.show(…)`; immer vollständig, nicht nur die Änderung |
| Connector → Programm | was die Seite meldet | jedes JSON-Objekt, unverändert |

Lassen Sie die Verbindung offen, auch wenn kein Gerät steckt: Der Connector merkt sich Seite und letzten Zustand. Zu sehen ist die
Seite, die zuletzt dazugekommen ist; hat jemand auf einem Gerät gewischt, bleibt es dort bei seiner Wahl, bis dieses Programm endet. Meldungen bekommt nur das
Programm, das auf dem Gerät zu sehen ist. Bricht die Verbindung ab, verbinden Sie sich neu und schicken die Seite
noch einmal.

**Die Seite**

- stellt `window.show = function (state) {…}` bereit und meldet mit `window.webkit.messageHandlers.connector.postMessage({…})`.
- Für iOS 9 nur ES5.
- Skripte stehen in `<script>` ohne `src`. Jedes läuft einzeln in einer eigenen Funktion, sobald die Seite steht. Was von außen erreichbar sein soll,
  gehört ausdrücklich an `window`. Knöpfe mit `addEventListener` statt `onclick="…"`, das Ereignis `load` kommt nicht mehr.
- Keine Sprungmarken (`href="#…"`): Sie ändern die Adresse, an der der Connector seine Seite erkennt, und die Anzeige bricht ab. Nehmen Sie `scrollTop`.
- Seitliches Wischen schaltet zum nächsten Programm. Braucht ein Teil der Seite es selbst, etwa ein Schieberegler, rufen Sie dort bei `touchstart`
  `stopPropagation()` auf. Mit `postMessage({connector:'next'})` oder `'previous'` schaltet die Seite auch selbst um; das Programm bekommt diese Meldung nicht.

**Wie es funktioniert:** Der Connector spricht über `usbmuxd` mit dem Dienst `com.apple.webinspector`, dem Weg, den auch Apples Safari für seinen
Web-Inspektor nimmt. Apple beschreibt ihn nicht offiziell und kann ihn ändern. Geschrieben wird nur in die Seite `data:,sesscue`, bei iOS 9 nur in
die Seite des Symbols, dazu einmal die vier Schritte in eine leere Safari-Seite. Eine `data:`-Seite hat immer eine eigene Herkunft (opaque origin), eine leere Seite dagegen erbt die der Webseite, die ihren Tab
geöffnet hat. Jedes Programm unter Ihrem Benutzerkonto darf den Socket benutzen, andere Benutzer nicht. Es gibt keinen Netzwerk-Code.

**Selbst bauen:** `swift test --package-path connector` und `bash connector/bauen.sh`, Ergebnis in `connector/build/`.

## Lizenz

[MIT](../LICENSE), wie SessCue. iPad, iPhone, Safari und iOS gehören ihren jeweiligen Inhabern; der Connector ist mit Apple nicht verbunden.
