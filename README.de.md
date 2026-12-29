# SessCue

**SessCue zeigt auf einen Blick, welche Ihrer Claude- und Codex-Sitzungen gerade auf Sie wartet.** Sie klicken auf die Karte, und das
richtige Fenster kommt nach vorn.

Wer mehrere Sitzungen gleichzeitig laufen lässt, kennt das: Eine ist seit zehn Minuten fertig, eine andere fragt um Erlaubnis, und beide
stecken in Fenstern, die man gerade nicht sieht. SessCue klingelt und zeigt, wer dran ist.

[English version](README.md)

<p align="center"><img src="bilder/tafel-de.png" width="884" alt="Die Tafel von SessCue: links drei Sitzungen, die auf Sie warten, rechts die arbeitenden und ruhenden"></p>

## Was die App macht

- **Eine Tafel für alle Sitzungen:** links unter *Sie sind dran* steht, was auf Sie wartet, rechts, was noch arbeitet oder ruht. Auf jeder
  Karte sehen Sie das Projekt, den Namen der Sitzung und seit wann sie wartet.
- **Ein Klick, und Sie sind da:** Das passende Fenster kommt nach vorn, auch wenn es unten im Dock liegt. Sein Rand leuchtet kurz auf, damit Sie es
  zwischen den anderen finden.
- **Ein Ton, wenn Sie gebraucht werden:** wenn eine Sitzung fertig ist, eine Frage hat, um Erlaubnis bittet oder mit einem Fehler
  abbricht. Solange Ihr Mikrofon an ist, bleibt SessCue still. Auf Wunsch sagt eine Stimme an, um welches Projekt es geht.
- **Claude und Codex:** Claude Code im Terminal und in der Claude-App, Codex im Terminal und in der ChatGPT-App.
- **Je Projekt anders:** Klicken Sie mit der rechten Maustaste auf eine Karte und wählen Sie einen eigenen Ton oder eine eigene Farbe.
- **Auch auf einem alten iPad oder iPhone:** Mit dem Zusatzprogramm [SessCue Connector](connector/README.de.md) steht die Tafel auf dem
  Schreibtisch neben Ihnen, nur über das Ladekabel.
- **Deutsch und Englisch,** nach der Sprache Ihres Mac.
- **Kostenlos.** Die App schickt nichts ins Internet, alles bleibt auf Ihrem Mac.

## Läuft das auf meinem Mac?

Klicken Sie oben links am Bildschirm auf den Apfel und dann auf **Über diesen Mac**.

- Neben **Chip** muss „Apple“ stehen, zum Beispiel „Apple M2“. Steht dort „Prozessor“ und „Intel“, läuft SessCue auf diesem Mac nicht.
- Neben **macOS** muss die Zahl 26 oder höher sein. Ist sie kleiner, hilft eine kostenlose Aktualisierung, jeder Mac mit Apple-Chip kann sie bekommen: Systemeinstellungen →
  Allgemein → Softwareupdate. Ausprobiert haben wir SessCue bisher nur mit macOS 27.

Außerdem brauchen Sie **Claude Code**, das Programm von Anthropic, mit dem Claude auf Ihrem Mac arbeitet. **Codex** von OpenAI ist
freiwillig. Gespräche auf claude.ai oder chatgpt.com im Browser zeigt SessCue nicht.

## Installieren

1. **Herunterladen und öffnen.** Klicken Sie auf
   [**SessCue herunterladen**](https://github.com/minimaltools4mac/sesscue/releases/latest/download/SessCue.dmg). Fragt Safari, ob Sie Downloads
   erlauben möchten, klicken Sie auf **Erlauben**. Öffnen Sie dann im Finder (das blaue Gesicht unten am Bildschirm) den Ordner
   **Downloads** und klicken Sie doppelt auf **SessCue.dmg**.
2. **In den Ordner „Programme“ ziehen.** Es öffnet sich ein kleines Fenster. Ziehen Sie darin SessCue mit der Maus auf den Ordner
   **Applications**. So heißt hier der Ordner „Programme“, in dem die Apps Ihres Mac liegen. Schließen Sie danach
   das kleine Fenster, und öffnen Sie SessCue von jetzt an immer aus dem Ordner „Programme“.
3. **Zum ersten Mal öffnen.** Beim ersten Mal hält Ihr Mac die App an. Er meldet, Apple habe nicht überprüfen können, ob sie frei von
   Schadsoftware ist. Das heißt nicht, dass etwas Schlechtes gefunden wurde. Apple hat die App gar nicht angesehen: Wir haben sie
   nicht eingereicht, weil das Geld kostet und SessCue ein kostenloses Freizeitprojekt ist. Der vollständige Programmtext ist hier öffentlich, jeder kann nachlesen, was die
   App tut. Sind Sie unsicher, zeigen Sie diese Seite vorher jemandem, der sich auskennt und dem Sie vertrauen.
   Klicken Sie also unten am Bildschirm auf das blaue Gesicht. In dem Fenster, das sich öffnet, klicken Sie links in der Liste auf
   **Programme** und dann doppelt auf SessCue. Klicken
   Sie in der Meldung auf **Fertig**, nicht auf den blauen Knopf *In den Papierkorb legen*.
4. **„Dennoch öffnen“ wählen.** Klicken Sie oben links auf den Apfel, dann auf **Systemeinstellungen** und dort links auf **Datenschutz &
   Sicherheit**. Scrollen Sie ganz nach unten. Klicken Sie bei SessCue auf **Dennoch öffnen**. Es kommt noch einmal eine Warnung mit
   derselben Bedeutung: Klicken Sie auch dort auf **Dennoch öffnen**, wieder nicht auf den blauen Knopf. Fragt Ihr Mac nach einem Passwort,
   ist es das, mit dem Sie sich an Ihrem Mac anmelden. Fehlt der Knopf, klicken Sie noch einmal doppelt auf SessCue wie in Schritt 3 und sehen
   dann wieder nach.

Jetzt öffnet sich die Tafel. Laufen gerade Claude-Sitzungen, stehen sie nach einigen Sekunden darauf. Jetzt fehlt noch die Verbindung.

## Einrichten

1. **Claude Code verbinden.** Klicken Sie oben rechts auf der Tafel auf das Zahnrad. Es öffnet sich das Fenster *Einstellungen*. Klicken Sie
   ganz unten neben **Claude Code** auf **Verbinden**. Daneben steht jetzt „Eingetragen, noch keine Meldung“. Das ist richtig so, und Claude Code müssen Sie nicht neu starten: Nach Ihrer ersten Aufgabe
   steht dort „Verbunden“ mit der Uhrzeit. Erst mit dieser Verbindung erfährt SessCue sofort, wenn eine Sitzung fertig ist, und kann klingeln.
2. **Codex verbinden.** Benutzen Sie Codex nicht, überspringen Sie diesen Schritt. Klicken Sie sonst in demselben Fenster neben **Codex** auf **Verbinden**. Beenden Sie dann Codex im
   Terminal, falls es läuft, und starten Sie es neu. Codex sagt, dass es neue „Hooks“ gibt, das sind Meldebefehle, und dass Sie sie prüfen
   sollen. Sie stammen von SessCue. Wählen Sie **Trust all and continue** („Allen vertrauen und weiter“). Danach beenden Sie auch die
   ChatGPT-App einmal und öffnen sie wieder.

**So merken Sie, dass es klappt:** Öffnen Sie Claude Code so wie immer, in der Claude-App oder im Terminal, und geben Sie ihm eine kleine
Aufgabe, zum Beispiel „Sag Hallo“. Die Sitzung, also dieses Gespräch, steht auf der Tafel unter *Arbeitet*. Sobald sie fertig ist, klingelt es, und sie wechselt nach *Sie sind dran*.

## Benutzen

- **Karte anklicken:** Das Fenster der Sitzung kommt nach vorn, und die Karte gilt als gesehen. In der Claude-App und in der ChatGPT-App
  ist es genau die richtige Sitzung. In Visual Studio Code ist es das richtige Fenster, wenn dort der Ordner der Sitzung geöffnet ist. Codex im
  Terminal sucht SessCue in dem Programm, in dem zuletzt Claude Code lief. Ausprobiert haben wir das Terminal
  in Visual Studio Code, eigene Terminal-Programme noch nicht.
- **Welche Sitzungen die Tafel zeigt,** wählen Sie in den Einstellungen ganz oben bei *Sitzungen zeigen*: **Nur offene**, **Letzte 24 Stunden** oder
  **Alle laufenden**. Was jede Auswahl bedeutet, steht darunter. Was arbeitet oder um Erlaubnis bittet, sehen Sie immer. Der Rest steckt unten rechts in
  der Zeile *weitere Sitzungen*; ein Klick klappt sie auf.
- **Zeigen, worum es geht:** Schalten Sie das in den Einstellungen ein, steht auf der Karte ein Satz aus der letzten Antwort. SessCue liest sie
  dafür nur auf Ihrem Mac und hebt sie nicht auf.
- **Vollbild:** Die Tafel macht sich gut auf einem zweiten Bildschirm. Klicken Sie ganz oben am Bildschirm, rechts in der Zeile mit
  der Uhr, auf das Symbol von SessCue (kleine gestapelte Rechtecke mit einer Figur) und dann auf **Vollbild (Esc beendet)**. Mit der Taste Esc geht es zurück.
- **Tafel zu?** SessCue läuft weiter und klingelt. Klicken Sie im Ordner „Programme“ doppelt auf SessCue, und die Tafel ist wieder da. Passiert
  nichts, klicken Sie noch einmal doppelt.
- **Immer dabei:** Klicken Sie oben auf das Symbol von SessCue und dann auf **Bei der Anmeldung starten**. Sonst öffnen Sie SessCue nach
  einem Neustart des Mac selbst.

## Was die App darf und warum

SessCue braucht keine besonderen Erlaubnisse: keine Bildschirmaufnahme, keinen Zugriff auf Mikrofon, Kamera oder Tastatur. Ob das Mikrofon
an ist, verrät macOS jeder App; mithören kann SessCue nicht.

- **Verbinden** trägt in die Einstellungen von Claude Code und Codex je einen Befehl ein, der SessCue meldet: „Sitzung X ist fertig“. Er
  schreibt Zeit, Kennung und Ordner der Sitzung in eine Datei auf Ihrem Mac. Nur wenn Sie *Zeigen, worum es geht* einschalten, legt er auch die
  letzte Antwort kurz dort ab; SessCue liest sie und löscht sie. Bevor SessCue die Einstellungen ändert, legt es eine Kopie in denselben Ordner. **Trennen** entfernt den Eintrag wieder.
- **Lesen:** SessCue sieht nach, welche Sitzungen laufen, wie sie heißen und in welchem Ordner sie arbeiten. Bei Codex durchsucht es dafür auch
  die Gesprächsdatei nach dem Zustand; gezeigt oder gespeichert wird daraus nichts.

## Gut zu wissen

- **Getestet** auf einem MacBook Pro mit M5 Max und macOS 27.3, mit Claude Code 2.1 und Codex 0.172 in Visual Studio Code, der Claude-App
  und der ChatGPT-App. Andere Macs und macOS 26 haben wir noch nicht ausprobiert.
- **Der Ton** kommt etwa sechs Sekunden, nachdem Claude um Erlaubnis bittet. Bei Auswahlfragen und Fehlern haben wir ihn noch nicht im Alltag geprüft.
- **Codex und Erlaubnisse:** Haben Sie Codex etwas erlaubt, kann *Möchte eine Freigabe* noch bis zu einer halben Minute stehen bleiben.
  Codex meldet nicht, dass Sie zugestimmt haben.
- **Terminal mit Codex geschlossen:** Die Karte verschwindet nach etwa einer Minute.
- **Nach einem Update** von Claude Code, Codex oder der Apps kann es sein, dass Karten fehlen. SessCue liest Angaben, die nicht offiziell
  beschrieben sind. Dann hilft nur eine neue Fassung von SessCue.

## Wenn etwas nicht klappt

- **Ich finde SessCue nicht:** Unten im Dock, der Leiste mit den Programmen, steht kein Symbol. Klicken Sie im Ordner „Programme“ doppelt auf SessCue, dann öffnet sich die
  Tafel. Passiert nichts, klicken Sie noch einmal doppelt. Das Symbol ist ganz oben am Bildschirm, rechts in der Zeile mit der Uhr: kleine gestapelte Rechtecke mit einer Figur.
- **Es klingelt nicht:** Klicken Sie auf das Zahnrad. Steht neben *Claude Code* „Verbunden“ mit einer Uhrzeit? Ist *Klingeln, wenn eine
  Sitzung Sie braucht* eingeschaltet? Ist der Bildschirm aus oder das Mikrofon an, schweigt SessCue mit Absicht.
- **Codex-Karten fehlen oder bleiben auf „Ruht“:** Wiederholen Sie Schritt 2 unter „Einrichten“.
- **Eine Sitzung fehlt:** Sehen Sie unten rechts unter *weitere Sitzungen* nach oder stellen Sie *Sitzungen zeigen* auf **Alle laufenden**.
- **„SessCue ist beschädigt“:** Legen Sie SessCue und „SessCue.dmg“ in den Papierkorb und laden Sie die App noch einmal herunter.

## Entfernen

1. Klicken Sie im Ordner „Programme“ doppelt auf SessCue, dann auf der Tafel oben rechts auf das Zahnrad und neben *Claude Code* auf **Trennen**, und auch neben *Codex*, falls Sie es verbunden haben.
   Tun Sie das zuerst, sonst schreiben Claude Code und Codex weiter Meldungen in eine Datei für SessCue, auch wenn es längst gelöscht ist.
2. Klicken Sie oben am Bildschirm auf das Symbol von SessCue. Steht vor *Bei der Anmeldung starten* ein Haken, klicken Sie darauf. Öffnen Sie
   das Menü noch einmal und klicken Sie auf **Beenden**.
3. Ziehen Sie SessCue aus dem Ordner „Programme“ in den Papierkorb, dazu **SessCue.dmg** aus dem Ordner „Downloads“.

Zurück bleiben ein kleiner Ordner mit den Zeiten der letzten Meldungen und die Kopie der Einstellungen. Beides stört nicht; wo es liegt, steht unter
„Für Kundige“.

## Für Kundige

- **Woher die Angaben kommen:** `claude agents --json` und `~/.claude/sessions`; für Codex `~/.codex/thread-writer-locks`,
  `~/.codex/state_*.sqlite` und die Sitzungsdateien, alles nur lesend. Die Meldebefehle stehen in `~/.claude/settings.json` (Notification,
  Stop, StopFailure, UserPromptSubmit) und `~/.codex/hooks.json` (UserPromptSubmit, PermissionRequest, Stop, Interrupt). Das Skript dazu ist
  [`meldung.sh`](mac/hook/meldung.sh).
- **Netzwerk:** Mit dem Connector spricht SessCue über eine Datei-Verbindung (Unix-Socket) auf demselben Mac.
- **Nicht bei Apple geprüft:** Die App ist nur ad hoc signiert, nicht notarisiert und nicht im App Store.
- **Reste löschen:** der Ordner `~/Library/Application Support/SessCue`, die Kopien `~/.claude/settings_backup_sesscue_*.json` und
  `~/.codex/hooks_backup_sesscue_*.json`, die Einstellungen mit `defaults delete io.github.sesscue`.
- **Marken:** Claude und Claude Code gehören Anthropic, Codex und ChatGPT gehören OpenAI, iPad und iPhone gehören Apple. SessCue ist ein
  unabhängiges Projekt und mit keinem davon verbunden.

### Selbst bauen

Sie brauchen Xcode oder die Command Line Tools (`xcode-select --install`).

```
swift test --package-path mac
bash mac/bauen.sh
```

App und DMG liegen danach in `mac/build/`. Die Kommentare im Code sind auf Deutsch.

## Selbst etwas bauen

Ein altes iPad am Ladekabel kann mehr als Sitzungen zeigen: Tasten für den Mac, Messwerte, eine Uhr, was Sie gerade brauchen. Programmieren müssen Sie
dafür nicht. Sagen Sie Claude Code oder Codex:

```
Hol dir github.com/minimaltools4mac/sesscue, lies dort zuerst AGENTS.md und bau mir damit etwas für mein altes iPad.
Frag mich, welches Gerät ich habe, was es zeigen und was eine Berührung auslösen soll.
```

Die Datei [AGENTS.md](AGENTS.md) (auf Englisch) ist für die beiden geschrieben. Darin steht, wie eine Seite auf das Gerät kommt, wie man sie prüft und worauf zu achten ist.

<p align="center"><img src="bilder/beispiel-touchfeld.png" width="435" alt="Acht farbige Tasten, die Programme öffnen und den Mac stumm schalten, darüber Uhrzeit, Prozessor und Akku"> <img src="bilder/beispiel-mac.png" width="435" alt="Prozessor, Kerne, Netz, Speicher und Akku des Mac"></p>

Zwei Versuche nur mit diesem Projekt und einem einzigen Auftrag, auf einem iPad der 3. Generation: Die Tasten links hat Claude Code in sechs Minuten gebaut, die Messwerte
rechts Codex in knapp neun (hier mit Beispielwerten). Es sind Beispiele, sie gehören nicht zum Download. Ihres sieht so aus, wie Sie es sich wünschen.

## Rückmeldung

Fehler gefunden oder auf einem anderen Mac ausprobiert? Schreiben Sie uns bitte eine
[Meldung](https://github.com/minimaltools4mac/sesscue/issues) mit Ihrem Mac-Modell, der macOS-Fassung und der Fassung von Claude Code oder Codex. Dafür
brauchen Sie ein kostenloses GitHub-Konto. Namen von Projekten und Sitzungen in Bildschirmfotos machen Sie vorher unkenntlich. SessCue ist
ein Freizeitprojekt, Antwortzeiten können wir nicht versprechen.

## Lizenz

[MIT](LICENSE): frei benutzen, ändern und weitergeben. Ohne Gewähr.
