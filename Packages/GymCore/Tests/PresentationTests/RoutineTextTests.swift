import Domain
import Presentation
import Testing

@Suite("Textos de las rutinas")
struct RoutineTextTests {
    @Test("el nombre corto es lo que va detrás del último guion; sin él, el nombre entero", arguments: [
        ("Full Body - Día 1", "Día 1"), ("Casa - Full Body - Día 2", "Día 2"), ("Empuje", "Empuje"), ("Full Body - ", "Full Body - "), ("Tren-superior", "Tren-superior"),
    ])
    func shortName(name: String, short: String) {
        #expect(RoutineText.shortName(name) == short)
    }

    @Test("el nombre corto y el color de una sesión salen de su rutina; borrada, su id y ninguno")
    func ofSession() {
        let routines = [Routine(id: "DIA1", name: "Full Body - Día 1", exerciseIDs: []), Routine(id: "CASA", name: "Casa", exerciseIDs: [])]
        #expect(routines.shortName(of: "DIA1") == "Día 1")
        #expect(routines.tint(of: "CASA") == .day2)
        #expect(routines.shortName(of: "BORRADA") == "BORRADA")
        #expect(routines.tint(of: "BORRADA") == nil)
    }
}
