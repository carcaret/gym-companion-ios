import Domain
import Testing

@Suite("La vez anterior de un ejercicio")
struct PreviousSessionTests {
    @Test("la última terminada de antes de ese día en la que se hizo, sin contar las saltadas")
    func previous() {
        let history = [
            makeSession("2026-12-01", completed: true, logs: [makeLog("press", weight: 50)]),
            makeSession("2026-12-04", completed: true, logs: [makeLog("press", weight: 55)]),
            makeSession("2026-12-08", completed: true, logs: [makeLog("press", weight: 60, skipped: true)]),
            makeSession("2026-12-11", completed: false, logs: [makeLog("press", weight: 65)]),
            makeSession("2026-12-15", completed: true, logs: [makeLog("press", weight: 70)]),
        ]
        #expect(history.previousSession(of: "press", before: "2026-12-15")?.log.weight == 55)
        #expect(history.previousSession(of: "press", before: "2026-12-04")?.date == "2026-12-01")
        #expect(history.previousSession(of: "press", before: "2026-12-01") == nil)
        #expect(history.previousSession(of: "curl", before: "2026-12-15") == nil)
    }
}
