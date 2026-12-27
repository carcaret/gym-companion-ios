import Domain
import Testing

/// La nota fija del ejercicio («Respaldo en el 3», #131).
@Suite("Nota fija del ejercicio")
struct ExerciseNoteTests {
    @Test("sin los espacios de los lados; vacía o solo espacios, no hay nota", arguments: [
        ("  Respaldo en el 3\n", "Respaldo en el 3"), ("", nil), (" \n ", nil), (nil, nil),
    ] as [(String?, String?)])
    func normalized(text: String?, note: String?) {
        #expect(Exercise(id: "press", name: "Press", note: text).note == note)
        var edited = Exercise(id: "press", name: "Press", note: "Otra")
        edited.note = text
        #expect(edited.note == note)
    }

    @Test("se cambia en el catálogo; en uno que no está, nada")
    func setInCatalog() {
        var catalog = Catalog([exercise("press", "Press", .pecho)])
        catalog.setNote("Respaldo en el 3", of: "press")
        #expect(catalog["press"] == Exercise(id: "press", name: "Press", group: .pecho, note: "Respaldo en el 3"))
        catalog.setNote("x", of: "otro")
        #expect(catalog.ids == ["press"])
        catalog.setNote(" ", of: "press")
        #expect(catalog["press"]?.note == nil)
    }

    @Test("editar el nombre o los grupos no la toca")
    func survivesUpdate() throws {
        var catalog = Catalog([Exercise(id: "press", name: "Press", note: "Respaldo en el 3")])
        try catalog.update("press", name: "Press inclinado", group: .pecho, secondaryGroups: [])
        #expect(catalog["press"]?.note == "Respaldo en el 3")
    }
}
