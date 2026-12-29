import Foundation

/// Eine Zeile aus `claude agents --json` oder eine Codex-Sitzung.
public struct ListenEintrag: Decodable, Sendable {
    public var sessionId: String
    public var pid: Int?
    public var cwd: String?
    public var name: String?
    public var kind: String?        // background · interactive
    public var status: String?      // busy · idle · waiting
    public var state: String?       // nur Hintergrund: working · blocked · done …
    public var waitingFor: String?
    public var startedAt: Double?   // Millisekunden seit 1970
    // Ab hier füllt es das Programm, Zeiten in Sekunden seit 1970.
    public var offen = true         // ein Fenster zeigt sie
    public var geschlossen: Double? // als sie zuletzt noch offen war
    public var app = false          // läuft in der Claude- oder ChatGPT-App
    public var zuletzt: Double?     // zuletzt gearbeitet
    public var werkzeug: String?    // Claude · Codex; leer, wenn nur Claude verbunden ist

    private enum CodingKeys: String, CodingKey { case sessionId, pid, cwd, name, kind, status, state, waitingFor, startedAt }

    public init(sessionId: String, pid: Int? = nil, cwd: String? = nil, name: String? = nil, kind: String? = nil, status: String? = nil,
                state: String? = nil, waitingFor: String? = nil, startedAt: Double? = nil) {
        self.sessionId = sessionId; self.pid = pid; self.cwd = cwd; self.name = name; self.kind = kind
        self.status = status; self.state = state; self.waitingFor = waitingFor; self.startedAt = startedAt
    }
}

/// Eine Zeile aus meldungen.jsonl. `gesehen` schreibt das Programm selbst, alles andere der Hook.
public struct Meldung: Codable, Sendable {
    public var zeit: Double         // Sekunden seit 1970
    public var sitzung: String?
    public var ordner: String?
    public var ereignis: String     // Notification · Stop · StopFailure · UserPromptSubmit · gesehen, bei Codex auch PermissionRequest · Interrupt
    public var art: String?
    public var helfer: [String]?
    public var quelle: String?      // codex, bei Claude leer
    public init(zeit: Double, sitzung: String?, ordner: String? = nil, ereignis: String, art: String? = nil, helfer: [String]? = nil, quelle: String? = nil) {
        self.zeit = zeit; self.sitzung = sitzung; self.ordner = ordner
        self.ereignis = ereignis; self.art = art; self.helfer = helfer; self.quelle = quelle
    }
}

/// Was die Tafel zeigt, siehe app/tafel/ZUSTAND.md.
public struct Zustand: Codable, Equatable, Sendable {
    public struct Ton: Codable, Equatable, Sendable { public var projekt: String; public var name: String?; public var uhr: String; public var werkzeug: String? = nil }
    public struct Sitzung: Codable, Equatable, Sendable {
        public var id: String, projekt: String, name: String, ort: String
        public var gruppe: String, grund: String?, seit: Int?, getippt: Bool
        public var offen: Bool     // fertig und gesehen, aber noch ohne Antwort
        public var satz: String?   // worum es geht, wörtlich aus der letzten Antwort
        public var anlass: Double? // Zeit der Meldung, die klingeln darf; leer, wenn schon angetippt oder zugeklappt
        public var zugeklappt: Bool = false     // steht unter „weitere Sitzungen“
        public var werkzeug: String? = nil
    }
    public var format = 1
    public var zeit: Int
    public var uhr: String
    public var fehler: String?
    public var ton: Ton?
    public var sitzungen: [Sitzung]
}
