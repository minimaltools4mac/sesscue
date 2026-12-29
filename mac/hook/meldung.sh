#!/bin/sh
# SessCue: schreibt je Meldung von Claude Code oder Codex eine Zeile, ohne Gesprächsinhalt.
# Nur wenn der Ordner „antworten“ da ist („Zeigen, worum es geht“ ist an und das Programm läuft), kommt der Text der letzten
# Antwort dorthin. Das Programm liest ihn einmal und löscht ihn. Erst der Text, dann die Zeile: Sie weckt das Programm.
# Eingetragen in ~/.claude/settings.json bei Notification, Stop, StopFailure und UserPromptSubmit ("async": true),
# in ~/.codex/hooks.json bei UserPromptSubmit, PermissionRequest, Stop und Interrupt, dort mit dem Argument „codex“ (Feld `quelle`).
umask 077
ORDNER="${SESSCUE_ORDNER:-$HOME/Library/Application Support/SessCue}"
mkdir -p "$ORDNER" 2>/dev/null
E=$(cat)
if [ -d "$ORDNER/antworten" ] && /usr/bin/pgrep -qx SessCue; then
  ID=$(printf '%s' "$E" | /usr/bin/jq -r 'select(.hook_event_name == "Stop") | .session_id // empty' 2>/dev/null)
  case "$ID" in ''|*[!A-Za-z0-9-]*) ;; *) printf '%s' "$E" | /usr/bin/jq -r '.last_assistant_message // empty' > "$ORDNER/antworten/$ID" 2>/dev/null ;; esac
fi
printf '%s' "$E" | /usr/bin/jq -c --arg quelle "$1" '{zeit: now, sitzung: .session_id, ordner: .cwd, ereignis: .hook_event_name,
  art: .notification_type, helfer: [.background_tasks[]?.type],
  quelle: (if $quelle == "" then null else $quelle end)}' >> "$ORDNER/meldungen.jsonl" 2>/dev/null
exit 0
