import CoreGraphics
import Testing
@testable import TafelKit

@Test func leuchtdauerStufen() {
    #expect(Leuchtdauer.stufen == [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 15, 20, 25, 30, 35, 40, 45, 50, 60, 70, 80, 90])
    #expect(Leuchtdauer.stelle(3) == 2 && Leuchtdauer.stelle(90) == 21)
    #expect(Leuchtdauer.stelle(12) == 9 && Leuchtdauer.stelle(0) == 0 && Leuchtdauer.stelle(500) == 21)     // von Hand gesetzte Werte
}

@Test func rahmenNurUmSichtbaresFenster() {
    let a = FensterLage(nummer: 1, lage: CGRect(x: 0, y: 0, width: 800, height: 600))
    let daneben = FensterLage(nummer: 2, lage: CGRect(x: 800, y: 0, width: 800, height: 600))
    let darueber = FensterLage(nummer: 3, lage: CGRect(x: 100, y: 100, width: 300, height: 200))
    #expect(freieLage(1, in: [a, darueber]) == a.lage)          // liegt vorn
    #expect(freieLage(1, in: [daneben, a]) == a.lage)           // nur nebeneinander
    #expect(freieLage(1, in: [darueber, a]) == nil)             // verdeckt
    #expect(freieLage(1, in: [daneben]) == nil)                 // geschlossen oder im Dock
}
