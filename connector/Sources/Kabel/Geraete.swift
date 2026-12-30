import Foundation
import Naht

/// Alle Geräte am USB-Kabel. Jedes hat seinen eigenen Thread, keines wartet auf ein anderes.
public final class Geraete: Geraetequelle {
    public var bereit: ((Anzeige) -> Void)?, weg: ((Anzeige) -> Void)?, gemeldet: ((Anzeige, String) -> Void)?
    /// Schickt das Startsymbol an ein Gerät; der Rückruf kommt auf der Hauptwarteschlange, wahr, wenn das Gerät es angenommen hat.
    public typealias Sendeaktion = (@escaping (Bool) -> Void) -> Void
    /// Fürs Menü. `sendeSymbol` fehlt, wo es kein Startsymbol zu schicken gibt. `unerprobt` nennt die Systemversion, wenn sie noch an keinem Gerät erprobt ist.
    public var lagen: (([(name: String, lage: Lage, sendeSymbol: Sendeaktion?, unerprobt: String?)]) -> Void)?
    private var angesteckt: [Int: Geraet] = [:]

    /// Diese Adresse öffnet auf dem neuen Weg das Startsymbol (im Vollbild) oder der Nutzer selbst in Safari.
    public static let adresse = Seite.adresse

    private let startseite: String, symbolbild: Data

    /// `startseite`: HTML mit der Anleitung fürs Startsymbol, nur für den alten Weg. `symbolbild`: PNG für das Startsymbol auf dem neuen Weg.
    public init(startseite: String, symbolbild: Data) { self.startseite = startseite; self.symbolbild = symbolbild }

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
        for (n, serie) in neu { let g = Geraet(n, serie: serie, startseite: startseite, symbolbild: symbolbild, quelle: self); angesteckt[n] = g; g.start() }
        neueLage()
    }

    func neueLage() { lagen?(angesteckt.sorted { $0.key < $1.key }.map { ($0.value.name, $0.value.lage, $0.value.sendeSymbol, $0.value.unerprobt) }) }
}
