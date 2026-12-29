import Foundation

/// Was in welche Einstellungen kommt.
public struct Ziel: Sendable {
    let ereignisse: [String]    // alphabetisch: `da` vergleicht sortiert
    let zusatz: String          // Argument für das Melde-Skript
    public static let claude = Ziel(ereignisse: ["Notification", "Stop", "StopFailure", "UserPromptSubmit"], zusatz: "")
    public static let codex = Ziel(ereignisse: ["Interrupt", "PermissionRequest", "Stop", "UserPromptSubmit"], zusatz: " codex")
}

/// Trägt die Hooks von SessCue in die Einstellungen von Claude Code oder Codex ein oder entfernt sie.
public enum Verbinden {
    public enum Ergebnis: Equatable, Sendable { case geaendert, unveraendert, fehler(String) }

    public static func verbinden(_ datei: URL, _ ziel: Ziel = .claude) -> Ergebnis { aendere(datei, ziel, "if da then empty else weg | neu end") }

    public static func trennen(_ datei: URL, _ ziel: Ziel = .claude) -> Ergebnis { aendere(datei, ziel, "weg as $n | if $n == . then empty else $n end") }

    /// Alle vier Einträge vorhanden.
    public static func eingetragen(_ datei: URL, _ ziel: Ziel = .claude) -> Bool {
        (try? jq(echte(datei), ziel, "da")) == Data("true\n".utf8)
    }

    /// `da` = unser Befehl genau einmal je Ereignis, ohne Einschränkung; `weg` rührt nur an, was unseren Befehl enthält.
    private static let filter = #"""
        def ereignisse: $ARGS.positional;
        def eintrag: {hooks: [{type: "command", command: ("sh \"$HOME/Library/Application Support/SessCue/meldung.sh\"" + $zusatz), async: true}]};
        def unser: (.command // "") | contains("/SessCue/meldung.sh");
        def gruppe: any(.hooks[]?; unser);
        def da: [(.hooks // {}) | to_entries[] | .key as $e | .value[] | select(gruppe) | (.matcher // "") as $m | .hooks[] | select(unser) | [$e, $m, .]]
          | sort == [ereignisse[] | [., "", eintrag.hooks[0]]];
        def weg:
          if any(.hooks[]?[]?; gruppe) then
            .hooks |= with_entries(
              if any(.value[]?; gruppe) then
                .value |= map(if gruppe then (.hooks |= map(select(unser | not)) | select(.hooks | length > 0)) else . end)
                | select(.value | length > 0)
              else . end)
            | if .hooks == {} then del(.hooks) else . end
          else . end;
        def neu: reduce ereignisse[] as $e (.; .hooks[$e] += [eintrag]);
        if length > 1 or any(.[]; type != "object") then error("kein einzelnes Objekt") else (.[0] // {}) end |
        """#

    private struct Unlesbar: Error {}

    /// Folgt Verknüpfungen, auch wenn ihr Ziel noch fehlt.
    private static func echte(_ datei: URL) -> URL {
        var url = datei.resolvingSymlinksInPath()
        for _ in 0..<8 {
            guard let weiter = try? FileManager.default.destinationOfSymbolicLink(atPath: url.path) else { break }
            url = URL(fileURLWithPath: weiter, relativeTo: url.deletingLastPathComponent()).absoluteURL
        }
        return url
    }

    /// Eine fehlende oder leere Datei zählt als `{}`.
    private static func jq(_ datei: URL, _ ziel: Ziel, _ schritt: String) throws -> Data {
        let lauf = Process(), ausgabe = Pipe()
        lauf.executableURL = URL(fileURLWithPath: "/usr/bin/jq")
        lauf.arguments = ["--slurp", "--arg", "zusatz", ziel.zusatz, filter + schritt, FileManager.default.fileExists(atPath: datei.path) ? datei.path : "/dev/null",
                          "--args"] + ziel.ereignisse
        lauf.standardOutput = ausgabe
        lauf.standardError = FileHandle.nullDevice
        try lauf.run()
        let daten = ausgabe.fileHandleForReading.readDataToEndOfFile()
        lauf.waitUntilExit()
        guard lauf.terminationStatus == 0 else { throw Unlesbar() }
        return daten
    }

    private static func aendere(_ datei: URL, _ ziel: Ziel, _ schritt: String) -> Ergebnis {
        let fm = FileManager.default, datei = echte(datei), ordner = datei.deletingLastPathComponent()
        do {
            let neu = try jq(datei, ziel, schritt)
            if neu.isEmpty { return .unveraendert }
            try fm.createDirectory(at: ordner, withIntermediateDirectories: true)
            let tag = Date().formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
            let kopie = ordner.appendingPathComponent("\(datei.deletingPathExtension().lastPathComponent)_backup_sesscue_\(tag).\(datei.pathExtension)")
            if fm.fileExists(atPath: datei.path), !fm.fileExists(atPath: kopie.path) { try fm.copyItem(at: datei, to: kopie) }
            try neu.write(to: datei, options: .atomic)  // ersetzt in einem Zug, die Dateirechte bleiben
            return .geaendert
        } catch is Unlesbar {
            return .fehler(t("Die Datei \(datei.path) ist nicht lesbar oder kein gültiges JSON-Objekt. Sie wurde nicht verändert.",
                             "The file \(datei.path) can’t be read or isn’t a valid JSON object. It was not changed."))
        } catch {
            return .fehler(t("Die Datei \(datei.path) konnte nicht geändert werden: \(error.localizedDescription)", "The file \(datei.path) couldn’t be changed: \(error.localizedDescription)"))
        }
    }
}
