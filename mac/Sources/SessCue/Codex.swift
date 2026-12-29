import Foundation
import SQLite3
import TafelKit

/// Findet die Codex-Sitzungen, die gerade geladen sind (Terminal und ChatGPT-App). Liest nur. Es sind Codex-Interna:
/// Ändern sie sich, fehlen die Codex-Karten, sonst nichts.
final class Codex {
    static let ordner = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
    static let datei = ordner.appendingPathComponent("hooks.json")
    private(set) var verbunden = false
    private var letzte: [CodexSitzung] = []
    private var gelesen: [String: (stand: Double, selbst: Bool, ende: (zeit: Double, fehler: Bool)?)] = [:]     // je Sitzung aus ihrer Datei

    func pruefe() { verbunden = Verbinden.eingetragen(Self.datei, .codex) }

    func sitzungen(_ meldungen: [Meldung]) -> [CodexSitzung] {
        let geladen = verbunden ? geladene() : [:]
        letzte.removeAll { geladen[$0.id] == nil }      // ist das Verzeichnis gerade nicht lesbar, bleiben die übrigen stehen
        guard !geladen.isEmpty, let pfad = verzeichnis() else { return letzte }
        var db: OpaquePointer?, frage: OpaquePointer?
        defer { sqlite3_finalize(frage); sqlite3_close(db) }
        guard sqlite3_open_v2(pfad, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else { return letzte }
        sqlite3_busy_timeout(db, 200)
        // Nur, was ein Mensch führt: `exec`-Läufe, Unteragenten und Aufträge anderer Programme haben andere Herkunft.
        // `recency_at` statt `updated_at`: Das ändert Codex auch bei Sitzungen, in denen niemand gearbeitet hat.
        guard sqlite3_prepare_v2(db, """
            select id, name, cwd, originator, rollout_path, recency_at from threads
            where archived = 0 and source in ('vscode', 'cli') and originator in ('codex-tui', 'Codex Desktop', 'codex_work_desktop')
            """, -1, &frage, nil) == SQLITE_OK else { return letzte }
        func text(_ i: Int32) -> String? { sqlite3_column_text(frage, i).map { String(cString: $0) } }
        var alle: [CodexSitzung] = []
        var schritt = sqlite3_step(frage)
        while schritt == SQLITE_ROW {
            defer { schritt = sqlite3_step(frage) }
            guard let id = text(0), let seit = geladen[id], let cwd = text(2), let datei = text(4) else { continue }
            let geaendert = (try? FileManager.default.attributesOfItem(atPath: datei)[.modificationDate] as? Date)?.timeIntervalSince1970
            let meldung = meldungen.last { $0.sitzung == id && $0.quelle == "codex" }?.ereignis
            if meldung == "UserPromptSubmit" || meldung == "PermissionRequest", let geaendert, gelesen[id]?.stand != geaendert, let neu = lies(datei) { gelesen[id] = (geaendert, neu.selbst, neu.ende) }
            alle.append(CodexSitzung(id: id, name: text(1), ordner: cwd, app: text(3) != "codex-tui", geladen: seit, zuletzt: sqlite3_column_double(frage, 5),
                                     dateiZeit: geaendert, selbst: gelesen[id]?.selbst ?? false, ende: gelesen[id]?.ende))
        }
        if schritt == SQLITE_DONE { letzte = alle }
        return letzte
    }

    /// Kennung und Zeit des Ladens: Solange Codex eine Sitzung hält, ist ihre Datei gesperrt. Nachfragen sperrt selbst nichts.
    private func geladene() -> [String: Double] {
        var g: [String: Double] = [:]
        for u in (try? FileManager.default.contentsOfDirectory(at: Self.ordner.appendingPathComponent("thread-writer-locks"), includingPropertiesForKeys: nil)) ?? [] where u.pathExtension == "lock" {
            let fd = open(u.path, O_RDONLY)
            guard fd >= 0 else { continue }
            defer { close(fd) }
            var s = Darwin.flock(l_start: 0, l_len: 0, l_pid: 0, l_type: Int16(F_WRLCK), l_whence: Int16(SEEK_SET)), i = stat()
            guard fcntl(fd, F_GETLK, &s) == 0, s.l_type != Int16(F_UNLCK), fstat(fd, &i) == 0 else { continue }
            g[u.deletingPathExtension().lastPathComponent] = Double(i.st_birthtimespec.tv_sec) + Double(i.st_birthtimespec.tv_nsec) / 1e9
        }
        return g
    }

    /// Die Nummer im Namen steigt mit dem Aufbau der Datenbank.
    private func verzeichnis() -> String? {
        ((try? FileManager.default.contentsOfDirectory(atPath: Self.ordner.path)) ?? []).filter { $0.hasPrefix("state_") && $0.hasSuffix(".sqlite") }
            .max { $0.compare($1, options: .numeric) == .orderedAscending }.map { Self.ordner.appendingPathComponent($0).path }
    }

    /// Aus der Sitzungsdatei, was Codex nicht meldet: ob es Rückfragen selbst entscheidet („Für mich genehmigen“) und ob die letzte Runde zu Ende ist.
    private func lies(_ datei: String) -> (selbst: Bool, ende: (zeit: Double, fehler: Bool)?)? {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: datei)) else { return nil }
        /// Die letzte Zeile dieser Art; in Gesprächstexten sind die Anführungszeichen maskiert.
        func zeile(_ art: String) -> Range<Data.Index>? {
            d.range(of: Data("\"type\":\"\(art)\"".utf8), options: .backwards).map { t in
                (d[..<t.lowerBound].lastIndex(of: 10).map { $0 + 1 } ?? d.startIndex)..<(d[t.upperBound...].firstIndex(of: 10) ?? d.endIndex)
            }
        }
        let selbst = zeile("turn_context").map { d[$0].range(of: Data(#""approvals_reviewer":"auto_review""#.utf8)) != nil } ?? false
        guard let ende = [zeile("task_complete"), zeile("turn_aborted")].compactMap({ $0 }).max(by: { $0.lowerBound < $1.lowerBound }),
              ende.lowerBound > zeile("task_started")?.lowerBound ?? d.startIndex,
              let o = try? JSONSerialization.jsonObject(with: d[ende]) as? [String: Any], let zeit = (o["timestamp"] as? String).flatMap(Self.uhr.date(from:)) else { return (selbst, nil) }
        return (selbst, (zeit.timeIntervalSince1970, (o["payload"] as? [String: Any])?["error"] is [String: Any]))
    }
    private static let uhr: ISO8601DateFormatter = { let u = ISO8601DateFormatter(); u.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; return u }()
}
