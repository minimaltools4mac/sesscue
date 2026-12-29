#!/bin/bash
# Gemeinsamer Schluss beider Bau-Skripte: Symbol einbauen, prüfen, signieren, DMG erzeugen.
# Aufruf: verpacken.sh <App-Bündel> <Name der DMG ohne Endung> <Installation.txt>. Signiert mit SIGNATUR (Name eines Zertifikats), sonst ad hoc.
set -euo pipefail
ORDNER="$(cd "$(dirname "$0")" && pwd)"
APP="$1"; NAME="$(basename "$APP" .app)"; DMG="$(dirname "$APP")/$2.dmg"; ZWISCHEN="$(mktemp -d)"
trap 'rm -rf "$ZWISCHEN"' EXIT

SATZ="$ZWISCHEN/AppIcon.iconset"; mkdir -p "$SATZ"
for G in 16 32 128 256 512; do
  sips -z $G $G "$ORDNER/symbole/$NAME.png" --out "$SATZ/icon_${G}x${G}.png" >/dev/null
  sips -z $((G*2)) $((G*2)) "$ORDNER/symbole/$NAME.png" --out "$SATZ/icon_${G}x${G}@2x.png" >/dev/null
done
iconutil -c icns "$SATZ" -o "$APP/Contents/Resources/AppIcon.icns"
cp "$ORDNER/LICENSE" "$APP/Contents/Resources/"

# grep endet nur bei „nichts gefunden“ mit 1; Treffer (0) und Lesefehler (2) brechen ab.
strip -S "$APP/Contents/MacOS/"*
TREFFER=0; LC_ALL=C grep -a -r -q '/Users/' "$APP" || TREFFER=$?
if [ "$TREFFER" -ne 1 ]; then echo "ABBRUCH: Benutzerpfade im Bündel oder Prüfung gescheitert" >&2; exit 1; fi
codesign --force -s "${SIGNATUR:--}" "$APP"
echo "FERTIG: $APP"

INHALT="$ZWISCHEN/dmg"; mkdir "$INHALT"
cp -R "$APP" "$INHALT/"; ln -s /Applications "$INHALT/Applications"; cp "$3" "$INHALT/Installation.txt"
hdiutil create -quiet -volname "$NAME" -srcfolder "$INHALT" -ov -format UDZO "$DMG"
echo "FERTIG: $DMG"
