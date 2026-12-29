import Foundation
import Naht

/// Alle Geräte am USB-Kabel. Jedes hat seinen eigenen Thread, keines wartet auf ein anderes.
public final class Geraete: Geraetequelle {
    public var bereit: ((Anzeige) -> Void)?, weg: ((Anzeige) -> Void)?, gemeldet: ((Anzeige, String) -> Void)?, lagen: (([(name: String, lage: Lage)]) -> Void)?
    private var angesteckt: [Int: Geraet] = [:]

    /// Diese Adresse öffnet der Nutzer ab iOS 16 in Safari.
    public static let adresse = Seite.adresse

    private let startseite: String

    /// `startseite`: HTML mit der Anleitung fürs Startsymbol, nur für iOS 9.
    public init(startseite: String) { self.startseite = startseite }

    public func start() {
        Thread.detachNewThread { [weak self] in
            while self != nil {
                autoreleasepool { if let g = Usbmuxd.geraete() { DispatchQueue.main.async { self?.gleicheAb(g) } } }
                sleep(3)
            }
        }
    }

    /// Nach jedem Anstecken vergibt macOS eine neue Nummer; ein wieder angestecktes Gerät ist also ein neues.
    private func gleicheAb(_ da: [Int: String]) {
        let fort = angesteckt.filter { da[$0.key] == nil }, neu = da.filter { angesteckt[$0.key] == nil }
        if fort.isEmpty, neu.isEmpty { return }
        for (n, g) in fort { angesteckt[n] = nil; g.steckeAb() }
        for (n, serie) in neu { let g = Geraet(n, serie: serie, startseite: startseite, quelle: self); angesteckt[n] = g; g.start() }
        neueLage()
    }

    func neueLage() { lagen?(angesteckt.sorted { $0.key < $1.key }.map { ($0.value.name, $0.value.lage) }) }
}
