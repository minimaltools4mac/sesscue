#!/bin/bash
# Baut build/SessCue Connector.app und build/SessCue-Connector.dmg.
set -euo pipefail
ORDNER="$(cd "$(dirname "$0")" && pwd)"
APP="$ORDNER/build/SessCue Connector.app"
swift build --package-path "$ORDNER" -c release
BIN="$(swift build --package-path "$ORDNER" -c release --show-bin-path)/SessCueConnector"
rm -rf "$APP"; mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BIN" "$APP/Contents/MacOS/"
cp "$ORDNER/Info.plist" "$APP/Contents/"
bash "$ORDNER/../verpacken.sh" "$APP" SessCue-Connector "$ORDNER/Installation.txt"
