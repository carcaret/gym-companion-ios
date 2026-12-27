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
}
