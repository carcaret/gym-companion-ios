import Testing
@testable import ViewModels

@MainActor
@Suite("Ordenar: levantar, soltar y cancelar")
struct ReorderModelTests {
    private func lifted(_ item: String = "a", at finger: Double = 105) -> ReorderModel<String> {
        let model = ReorderModel<String>()
        model.viewport = VerticalSpan(top: 100, bottom: 200)
        // La «a», abierta; la «d», fuera de la pantalla.
        model.place("a", at: VerticalSpan(top: 100, bottom: 170))
        model.place("b", at: VerticalSpan(top: 170, bottom: 185))
        model.place("c", at: VerticalSpan(top: 185, bottom: 200))
        model.lift(item, among: ["a", "b", "c", "d"], rowHeight: 10, at: finger)
        return model
    }

    @Test("levantar una la encoge todo")
    func lift() {
        let model = lifted()
        #expect(model.isDragging)
        #expect(model.drag?.items == ["a", "b", "c", "d"])
    }

    @Test("cada fila sale de la cabecera de su tarjeta; las que no se ven, a continuación")
    func startCenters() {
        let model = lifted()
        #expect(["a", "b", "c", "d"].map(model.startCenter(of:)) == [105, 175, 190, 205])
    }

    @Test("las que quedan por encima de lo que se ve salen antes de la primera")
    func startCentersAbove() {
        let model = ReorderModel<String>()
        model.viewport = VerticalSpan(top: 100, bottom: 200)
        model.place("a", at: VerticalSpan(top: 100, bottom: 115))
        model.place("c", at: VerticalSpan(top: 100, bottom: 115))
        // La lista ha dejado de pintar la «a»: su sitio de antes ya no vale.
        model.place("a", at: nil)
        model.lift("c", among: ["a", "b", "c"], rowHeight: 10, at: 105)
        #expect(["a", "b", "c"].map(model.startCenter(of:)) == [85, 95, 105])
    }

    @Test("al soltar mueve, y la capa sigue hasta que el orden nuevo está puesto")
    func drop() async {
        let model = lifted()
        model.move(to: 125)
        var moves: [[Int]] = []
        var isDraggingWhileMoving = false
        await model.drop { from, offset in
            moves.append([from, offset])
            isDraggingWhileMoving = model.isDragging
        }
        #expect(moves == [[0, 3]])
        #expect(isDraggingWhileMoving, "Si se quita antes, se ve un momento el orden antiguo")
        #expect(!model.isDragging)
        #expect(model.drag == nil)
    }

    @Test("soltar sin mover no cambia nada")
    func dropInPlace() async {
        let model = lifted()
        await model.drop { _, _ in Issue.record("No hay nada que mover") }
        #expect(!model.isDragging)
    }

    @Test("cancelar (una llamada) lo deja todo como estaba")
    func cancel() async {
        let model = lifted()
        model.move(to: 125)
        model.cancel()
        #expect(!model.isDragging)
        await model.drop { _, _ in Issue.record("Ya estaba cancelado") }
    }

    @Test("si la lista cambia a mitad (el reloj termina el entreno), se cancela")
    func itemsChanged() {
        let model = lifted()
        model.itemsChanged(to: ["a", "b", "c", "d"])
        #expect(model.isDragging, "Con lo mismo, sigue")
        model.itemsChanged(to: ["a", "b"])
        #expect(!model.isDragging)
    }

    @Test("el orden nuevo que pone el propio arrastre no lo cancela, ni se levanta otra mientras")
    func settling() async {
        let model = lifted()
        model.move(to: 125)
        await model.drop { _, _ in
            model.itemsChanged(to: ["b", "c", "a", "d"])
            model.cancel()
            model.lift("b", among: ["b", "c", "a", "d"], rowHeight: 10, at: 105)
            #expect(model.drag?.items.first == "a")
        }
        #expect(!model.isDragging)
    }
}
