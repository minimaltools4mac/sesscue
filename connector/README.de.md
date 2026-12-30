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
| **iOS 16, iPadOS 16** | iPhone 8, iOS 16.1.2 | eigenes Symbol auf dem Home-Bildschirm, füllt den ganzen Bildschirm |
| **iOS 17, iPadOS 17** | iPad (6. Generation), iPadOS 17.7.12 | eigenes Symbol auf dem Home-Bildschirm, füllt den ganzen Bildschirm |
| **iOS 26, iPadOS 26** | iPad Pro 11″ (1. Generation), iPadOS 26.7.5 | eigenes Symbol auf dem Home-Bildschirm, füllt den ganzen Bildschirm |

Die Zahl finden Sie auf dem Gerät unter **Einstellungen** → **Allgemein** → **Info**, bei „Version“, „iOS-Version“ oder
„iPadOS-Version“.

**Steht Ihr System nicht in der Tabelle, probiert der Connector es trotzdem:** vor Version 11 so wie bei iOS 9, ab Version 11 so wie bei iOS 16. Das Menü
sagt es Ihnen ehrlich in einer grauen Zeile unter dem Gerät, zum Beispiel „System 18.2 ist noch nicht erprobt“. iOS und iPadOS 13 bis 15, 18 und neuere als 26 gehen
vermutlich wie 16, 17 und 26, ausprobiert sind sie nicht. Bei iOS 11 bis 12.1 klappt es voraussichtlich nicht, iOS 10 und iOS 12.2 bis 12.5 sind ein
Versuch, und mit iOS 8 und älter bleibt es womöglich bei „wird verbunden …“. Haben Sie so ein System ausprobiert, nennen Sie uns in einem
[Issue](https://github.com/minimaltools4mac/sesscue/issues) Gerät und Version und ob es ging, ohne Namen und Seriennummern.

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
2. **Web-Inspektor einschalten.** Tippen Sie auf dem Gerät auf **Einstellungen** → **Safari** → **Erweitert** (ab iOS 18: **Einstellungen** →
   **Apps** → **Safari** → **Erweitert**) und schalten Sie **Web-Inspektor** ein. Auf manchen Geräten heißt der Schalter **Webinformationen**.
3. **Nicht mehr von selbst sperren.** Tippen Sie auf **Einstellungen** → **Anzeige & Helligkeit** → **Automatische Sperre** → **Nie**. Merken
   Sie sich, was dort vorher eingestellt war. Bei iOS 9 steht **Automatische Sperre** unter **Allgemein**.

## Die Anzeige starten

### iOS und iPadOS 11 und neuer (erprobt: 16, 17 und 26)

1. Klicken Sie am Mac oben auf das kleine iPad und dann unter Ihrem Gerät auf **Startsymbol schicken …**. Das Gerät steckt dabei am Kabel und ist
   entsperrt. Der Mac schickt ihm ein Profil, also eine kleine Einstellungsdatei.
2. Öffnen Sie auf dem Gerät die **Einstellungen** und tippen Sie oben auf **Profil geladen**, dann auf **Installieren**. Folgen Sie den Hinweisen auf
   dem Gerät. Es meldet, dass das Profil nicht signiert ist, also ohne geprüften Absender. Es enthält nur das Symbol. Danach liegt auf dem
   Home-Bildschirm das Symbol **SessCue**; ein schon vorhandenes wird ersetzt.
3. Tippen Sie das Symbol an. Die Anzeige erscheint im Vollbild, ohne Adresszeile und Tabs, wie eine eigene App. Beim nächsten Anstecken entsperren
   Sie das Gerät und tippen wieder auf das Symbol.

**Ohne Symbol** geht es auch. Sie können beides nebeneinander benutzen: Die Anzeige erscheint dort, wo Sie gerade hinsehen.

1. Öffnen Sie auf dem Gerät **Safari** und dann einen **neuen Tab**.
2. Tippen Sie in die Adresszeile genau `data:,sesscue`, also mit Doppelpunkt und Komma, ohne Leerzeichen und alles klein. Doppelpunkt
   und Komma finden Sie mit der Taste **123**. Tippen Sie dann auf **Öffnen**. Es erscheint eine leere Seite, auf der nur „sesscue“ steht.
3. Nach wenigen Sekunden erscheint die Anzeige. Lassen Sie diesen Tab offen. Beim nächsten Anstecken entsperren Sie das Gerät und holen in Safari
   diesen Tab nach vorn.

**Warum diese seltsame Adresse?** Das Symbol öffnet genau diese Adresse, Sie können sie auch selbst eintippen. Sie öffnet eine Seite, die nur auf
Ihrem Gerät entsteht und die Safari von allen Webseiten abschottet. Der Connector schreibt nur dorthin. So kann keine fremde Webseite mitlesen.

### iOS 10 und älter (erprobt: 9)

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
- **„System … ist noch nicht erprobt“:** Die graue Zeile ist ein Hinweis, kein Fehler. Mit dieser Version haben wir den Connector nicht ausprobiert,
  er versucht es trotzdem. Gehen Sie vor wie oben beschrieben. Bleibt es bei „entsperren und Symbol „SessCue“ antippen …“, obwohl die Seite offen ist,
  oder verlangt das Menü den Web-Inspektor, obwohl er an ist, dann passt der Connector noch nicht zu diesem System. [Claude Code oder
  Codex](#selbst-etwas-bauen) können ihn anpassen.
- **„Startsymbol schicken …“ fehlt im Menü:** Den Punkt gibt es nur ab iOS und iPadOS 11, wenn das Gerät dem Mac vertraut und der
  Web-Inspektor eingeschaltet ist.
- **„Profil geladen“ fehlt in den Einstellungen:** Ein geladenes Profil, das Sie nicht installieren, verschwindet nach einer Weile wieder. Lassen Sie
  das Gerät entsperrt und klicken Sie am Mac noch einmal auf **Startsymbol schicken …**.
- **Nach dem Schicken ist die Verbindung kurz weg:** Das kann vorkommen. Sie kommt von selbst wieder.
- **„Safari kann die Seite nicht öffnen“ oder es erscheint eine Suche:** In der eingetippten Adresse fehlt der Doppelpunkt oder das Komma, oder es steht
  ein Leerzeichen darin. Tippen Sie sie noch einmal.
- **Es bleibt bei „Verbinde mit dem Mac …“:** Drücken Sie die Home-Taste und tippen Sie noch einmal auf das Symbol.
- **Das Symbol zeigt nur das Wort „sesscue“:** Die Anzeige kommt erst, wenn das Gerät am Mac hängt und der Connector läuft. Prüfen Sie auch, ob das Gerät
  dem Mac vertraut und der Web-Inspektor eingeschaltet ist. Gleich nach dem Installieren des Symbols kann es ein bis zwei Minuten dauern: Manche Geräte
  (bei uns das iPhone 8) melden sich danach kurz vom Kabel ab und kommen von selbst wieder.
- **Es bleibt bei der leeren Seite mit „sesscue“:** Haben Sie die Adresse eingetippt, vergleichen Sie sie Zeichen für Zeichen: `data:,sesscue`. Sehen Sie
  dann am Mac im Menü des Connectors nach, was dort steht.

## Entfernen

1. Schalten Sie auf dem Gerät den Web-Inspektor wieder aus: **Einstellungen** → **Safari** → **Erweitert** (ab iOS 18: **Einstellungen** → **Apps** →
   **Safari** → **Erweitert**). Stellen Sie unter **Anzeige & Helligkeit** (bei iOS 9 unter **Allgemein**) auch die automatische Sperre wieder ein, zum
   Beispiel auf zwei Minuten. Schließen Sie den Tab. Bei iOS 10 und älter halten Sie das Symbol gedrückt, bis es wackelt, und tippen auf das ×.
2. Haben Sie ab iOS 11 das Startsymbol installiert, entfernen Sie es auf dem Gerät über sein Profil: **Einstellungen** → **Allgemein** →
   **VPN & Geräteverwaltung** → **SessCue** → **Profil entfernen**.
3. Klicken Sie am Mac oben auf das kleine iPad. Steht vor *Bei der Anmeldung starten* ein Haken, klicken Sie darauf. Öffnen Sie das Menü noch einmal
   und klicken Sie auf **Beenden**.
4. Ziehen Sie SessCue Connector aus dem Ordner „Programme“ in den Papierkorb.

Zurück bleibt der kleine Ordner `~/Library/Application Support/SessCue Connector`. Er stört nicht.

## Selbst etwas bauen

Ein altes iPad am Ladekabel kann mehr als Sitzungen zeigen: Tasten für den Mac, Messwerte, eine Uhr, was Sie gerade brauchen. Programmieren müssen Sie
dafür nicht. Sagen Sie Claude Code oder Codex:

```
Hol dir github.com/minimaltools4mac/sesscue, lies dort zuerst AGENTS.md und bau mir damit etwas für mein altes iPad.
Frag mich, welches Gerät ich habe, was es zeigen und was eine Berührung auslösen soll.
```

Die Datei [AGENTS.md](../AGENTS.md) (auf Englisch) ist für die beiden geschrieben. Darin steht, wie eine Seite auf das Gerät kommt, wie man sie prüft und worauf zu achten ist. Auf Ihrem Gerät
läuft ein System, mit dem es nicht klappt? Auch daran können sie den Connector anpassen.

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
Web-Inspektor nimmt. Apple beschreibt ihn nicht offiziell und kann ihn ändern. Geschrieben wird nur in die Seite `data:,sesscue`, bei iOS 10 und älter nur in
eine Symbol-Seite, deren Adresse mit `data:text/html` beginnt, dazu einmal die vier Schritte in eine leere Safari-Seite. Eine `data:`-Seite hat immer eine eigene Herkunft (opaque origin), eine leere Seite dagegen erbt die der Webseite, die ihren Tab
geöffnet hat. Das Startsymbol ab iOS 11 kommt über Apples Profil-Dienst am Kabel: ein nicht signiertes Profil, das nur einen Web-Clip
enthält, also ein Symbol, das eine Adresse öffnet. Es öffnet sie im Vollbild, im Programm `com.apple.SafariViewService`; auch dort schreibt der
Connector nur in die Seite `data:,sesscue`, und sind diese und eine in Safari offen, bekommt das Programm die Anzeige, das vorn ist. Jedes Programm
unter Ihrem Benutzerkonto darf den Socket benutzen, andere Benutzer nicht. Es gibt keinen Netzwerk-Code.

**Selbst bauen:** `swift test --package-path connector` und `bash connector/bauen.sh`, Ergebnis in `connector/build/`.

## Lizenz

[MIT](../LICENSE), wie SessCue. iPad, iPhone, Safari und iOS gehören ihren jeweiligen Inhabern; der Connector ist mit Apple nicht verbunden.
