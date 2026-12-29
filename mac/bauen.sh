#!/bin/bash
# Baut build/SessCue.app und build/SessCue.dmg.
set -euo pipefail
ORDNER="$(cd "$(dirname "$0")" && pwd)"
APP="$ORDNER/build/SessCue.app"
swift build --package-path "$ORDNER" -c release
BIN="$(swift build --package-path "$ORDNER" -c release --show-bin-path)/SessCue"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/"
cp "$ORDNER/Info.plist" "$APP/Contents/"
cp "$ORDNER/../tafel/tafel.html" "$ORDNER/hook/meldung.sh" "$APP/Contents/Resources/"
bash "$ORDNER/../verpacken.sh" "$APP" SessCue "$ORDNER/Installation.txt"
