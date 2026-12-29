import Foundation
import Testing
@testable import TafelKit

private let fm = FileManager.default
private let skript = "SessCue/meldung.sh"

private let voll = """
{
  "model": "opus",
  "notiz": "Grüße aus Köln – äöüß",
  "hooks": {
    "PreToolUse": [],
    "Stop": [
      {"hooks": [{"type": "command", "command": "say fertig"}]},
      {"matcher": "x", "hooks": [{"type": "command", "command": "echo Über"}]}
    ]
  },
  "env": {"A": "1"}
}
"""

/// Neuer Ordner je Test; `inhalt == nil` heißt: Datei fehlt.
private func datei(_ inhalt: String?) throws -> URL {
    let ordner = fm.temporaryDirectory.appendingPathComponent("verbinden-\(UUID().uuidString)")
    try fm.createDirectory(at: ordner, withIntermediateDirectories: true)
    let url = ordner.appendingPathComponent("settings.json")
    if let inhalt { try Data(inhalt.utf8).write(to: url) }
    return url
}

private func text(_ url: URL) throws -> String { try String(contentsOf: url, encoding: .utf8) }

private func objekt(_ text: String) throws -> NSDictionary {
    try #require(try JSONSerialization.jsonObject(with: Data(text.utf8)) as? NSDictionary)
}

private func kopien(_ url: URL) throws -> [URL] {
    let ordner = url.deletingLastPathComponent()
    return try fm.contentsOfDirectory(atPath: ordner.path).filter { $0.hasPrefix("settings_backup_sesscue_") }
        .map { ordner.appendingPathComponent($0) }
}

private func befehle(_ url: URL, _ ereignis: String) throws -> [String] {
    let hooks = try objekt(text(url))["hooks"] as? [String: [[String: Any]]]
    return (hooks?[ereignis] ?? []).flatMap { $0["hooks"] as? [[String: Any]] ?? [] }.compactMap { $0["command"] as? String }
}

@Suite struct VerbindenTests {
    @Test(arguments: [nil, "", " \n"] as [String?])
    func fehlendOderLeer(inhalt: String?) throws {
        let url = try datei(inhalt)
        #expect(!Verbinden.eingetragen(url))
        #expect(Verbinden.trennen(url) == .unveraendert)
        #expect(Verbinden.verbinden(url) == .geaendert)
        #expect(Verbinden.eingetragen(url))
        for e in ["Notification", "Stop", "StopFailure", "UserPromptSubmit"] {
            #expect(try befehle(url, e) == [#"sh "$HOME/Library/Application Support/SessCue/meldung.sh""#])
        }
        #expect(Verbinden.trennen(url) == .geaendert)
        #expect(try objekt(text(url)) == [:])
    }

    @Test func fehlenderOrdnerWirdAngelegt() throws {
        let url = try datei(nil).deletingLastPathComponent().appendingPathComponent("neu/settings.json")
        #expect(Verbinden.verbinden(url) == .geaendert)
        #expect(Verbinden.eingetragen(url))
    }

    @Test func fremdesBleibtUndTrennenStelltHer() throws {
        let url = try datei(voll)
        #expect(Verbinden.verbinden(url) == .geaendert)
        #expect(try befehle(url, "Stop").count == 3)
        #expect(try text(url).contains("Grüße aus Köln – äöüß"))
        // Reihenfolge der Schlüssel bleibt.
        let neu = try text(url)
        let stellen = try ["\"model\"", "\"notiz\"", "\"hooks\"", "\"env\""].map { try #require(neu.range(of: $0)).lowerBound }
        #expect(stellen == stellen.sorted())
        #expect(Verbinden.trennen(url) == .geaendert)
        #expect(try objekt(text(url)) == objekt(voll))
        #expect(!Verbinden.eingetragen(url))
    }

    @Test func fremderBefehlInDerselbenGruppe() throws {
        let url = try datei("""
        {"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "say fertig"}, {"type": "command", "command": "sh alt/\(skript)"}]}],
                   "SessionStart": [{"hooks": [{"type": "command", "command": "sh alt/\(skript)"}]}]}}
        """)
        #expect(!Verbinden.eingetragen(url))
        #expect(Verbinden.verbinden(url) == .geaendert)
        #expect(try befehle(url, "Stop").first == "say fertig")
        #expect(try befehle(url, "Stop").count == 2)
        #expect(try befehle(url, "SessionStart") == [])
        #expect(!(try text(url).contains("SessionStart")))
        #expect(!(try text(url).contains("alt/")))
    }

    @Test func zweimalVerbindenSchreibtNicht() throws {
        let url = try datei(voll)
        #expect(Verbinden.verbinden(url) == .geaendert)
        let erster = try text(url)
        let nummer = try fm.attributesOfItem(atPath: url.path)[.systemFileNumber] as? Int
        #expect(Verbinden.verbinden(url) == .unveraendert)
        #expect(try text(url) == erster)
        #expect(try fm.attributesOfItem(atPath: url.path)[.systemFileNumber] as? Int == nummer)
    }

    @Test func sicherungWirdNichtUeberschrieben() throws {
        let url = try datei(voll)
        #expect(Verbinden.verbinden(url) == .geaendert)
        #expect(Verbinden.trennen(url) == .geaendert)
        let alle = try kopien(url)
        #expect(alle.count == 1)
        #expect(try text(try #require(alle.first)) == voll)
    }

    @Test(arguments: ["{kaputt", "{} {}", "[1]", "null", #"{"hooks": "x"}"#])
    func unbrauchbaresBleibt(inhalt: String) throws {
        let url = try datei(inhalt)
        guard case .fehler = Verbinden.verbinden(url) else { Issue.record("kein Fehler gemeldet"); return }
        #expect(Verbinden.trennen(url) != .geaendert)
        #expect(!Verbinden.eingetragen(url))
        #expect(try text(url) == inhalt)
        #expect(try kopien(url).isEmpty)
    }

    @Test(arguments: [true, false])
    func verknuepfungBleibt(zielDa: Bool) throws {
        let echt = try datei(zielDa ? voll : nil)
        let link = try datei(nil)
        try fm.createSymbolicLink(at: link, withDestinationURL: echt)
        #expect(Verbinden.verbinden(link) == .geaendert)
        #expect(try fm.destinationOfSymbolicLink(atPath: link.path) == echt.path)
        #expect(Verbinden.eingetragen(echt))
        #expect(try kopien(echt).count == (zielDa ? 1 : 0))
    }

    @Test func rechteBleiben() throws {
        let url = try datei(voll)
        try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: url.path)
        #expect(Verbinden.verbinden(url) == .geaendert)
        for f in try [url] + kopien(url) {
            #expect(try fm.attributesOfItem(atPath: f.path)[.posixPermissions] as? Int == 0o600)
        }
    }

    @Test func leererMatcherZaehltAlsVerbunden() throws {
        let url = try datei(nil)
        #expect(Verbinden.verbinden(url) == .geaendert)
        let mit = try text(url).replacingOccurrences(of: "\"hooks\": [", with: "\"matcher\": \"\", \"hooks\": [")
        try Data(mit.utf8).write(to: url)
        #expect(Verbinden.eingetragen(url))
        #expect(Verbinden.verbinden(url) == .unveraendert)
        try Data(mit.replacingOccurrences(of: "\"matcher\": \"\"", with: "\"matcher\": \"Bash\"").utf8).write(to: url)
        #expect(!Verbinden.eingetragen(url))
    }

    @Test func codex() throws {
        let url = try datei(nil).deletingLastPathComponent().appendingPathComponent("hooks.json")
        let probe = #"{"hooks": {"Stop": [{"hooks": [{"type": "command", "command": "SESSCUE_ORDNER=x sh /x/SessCue/meldung.sh", "async": true}]}]}}"#
        try Data(probe.utf8).write(to: url)
        #expect(!Verbinden.eingetragen(url, .codex))
        #expect(Verbinden.verbinden(url, .codex) == .geaendert)
        #expect(Verbinden.eingetragen(url, .codex) && !Verbinden.eingetragen(url))
        for e in ["UserPromptSubmit", "PermissionRequest", "Stop", "Interrupt"] {
            #expect(try befehle(url, e) == [#"sh "$HOME/Library/Application Support/SessCue/meldung.sh" codex"#])
        }
        #expect(try befehle(url, "Notification") == [])
        #expect(Verbinden.verbinden(url, .codex) == .unveraendert)
        let kopien = try fm.contentsOfDirectory(atPath: url.deletingLastPathComponent().path).filter { $0.hasPrefix("hooks_backup_sesscue_") && $0.hasSuffix(".json") }
        #expect(kopien.count == 1)
        #expect(Verbinden.trennen(url, .codex) == .geaendert)
        #expect(try objekt(text(url)) == [:])
    }
}
