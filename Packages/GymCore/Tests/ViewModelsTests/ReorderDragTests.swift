import Testing
@testable import ViewModels

// Propio de la app (2026-12-25): ordenar una lista manteniendo pulsado, con las filas encogidas.
// Filas de 10 pt en una lista que va del 100 al 200: caben diez.
private func drag(_ count: Int = 5, lifting source: Int, finger: Double) -> ReorderDrag<Int> {
    ReorderDrag(items: Array(0..<count), lifting: source, rowHeight: 10, viewport: VerticalSpan(top: 100, bottom: 200), finger: finger)!
}

@Suite("Ordenar: dónde va lo que se arrastra")
struct ReorderDragTargetTests {
    @Test("sin mover el dedo conserva su sitio, aunque el dedo esté a la altura de otro")
    func holdKeepsPlace() {
        let drag = drag(lifting: 0, finger: 135)
        #expect(drag.target == 0)
        #expect(drag.offset == nil)
    }

    @Test("el temblor del dedo no cuenta como mover")
    func tremble() {
        var drag = drag(lifting: 0, finger: 135)
        drag.move(to: 135 + ReorderDrag<Int>.tremble)
        #expect(drag.target == 0)
    }

    @Test("al mover, va al puesto que hay debajo del dedo", arguments: [(101.0, 0), (115, 1), (129, 2), (149, 4)])
    func underFinger(finger: Double, target: Int) {
        var drag = drag(lifting: 0, finger: 175)
        drag.move(to: finger)
        #expect(drag.target == target)
    }

    @Test("una vez movido, volver al punto de partida cuenta: manda el dedo")
    func backToStart() {
        var drag = drag(lifting: 0, finger: 135)
        drag.move(to: 165)
        drag.move(to: 135)
        #expect(drag.target == 3)
    }

    @Test("por encima de la primera o por debajo de la última, se queda en el extremo")
    func clamped() {
        var drag = drag(lifting: 2, finger: 125)
        drag.move(to: 20)
        #expect(drag.target == 0)
        drag.move(to: 900)
        #expect(drag.target == 4)
    }

    @Test("lo que se suelta, como el onMove de SwiftUI: hacia abajo, la posición de después")
    func offset() {
        var drag = drag(lifting: 1, finger: 115)
        drag.move(to: 135)
        #expect(drag.offset == 4)
        drag.move(to: 105)
        #expect(drag.offset == 0)
        drag.move(to: 115)
        #expect(drag.offset == nil, "En su sitio no hay nada que mover")
    }

    @Test("lo que no está en la lista no se levanta")
    func unknown() {
        #expect(ReorderDrag(items: [1, 2], lifting: 3, rowHeight: 10, viewport: VerticalSpan(top: 0, bottom: 100), finger: 5) == nil)
        #expect(ReorderDrag(items: [1, 2], lifting: 1, rowHeight: 0, viewport: VerticalSpan(top: 0, bottom: 100), finger: 5) == nil)
    }
}

@Suite("Ordenar: dónde se pinta cada fila")
struct ReorderDragLayoutTests {
    @Test("las filas van arriba, sin hueco, y la levantada bajo el dedo")
    func top() {
        let drag = drag(lifting: 0, finger: 160)
        #expect((1..<5).map(drag.center(of:)) == [115, 125, 135, 145])
        #expect(drag.center(of: 0) == 160)
    }

    @Test("las demás se apartan para dejar el hueco")
    func gap() {
        var down = drag(lifting: 1, finger: 115)
        down.move(to: 135)
        #expect([0, 2, 3, 4].map(down.center(of:)) == [105, 115, 125, 145])
        var up = drag(lifting: 3, finger: 135)
        up.move(to: 115)
        #expect([0, 1, 2, 4].map(up.center(of:)) == [105, 125, 135, 145])
    }

    @Test("al soltar, la levantada encaja en su puesto y el dedo ya no la mueve")
    func settled() {
        var drag = drag(lifting: 0, finger: 105)
        drag.move(to: 128)
        drag.settle()
        #expect(drag.center(of: 0) == 125)
        drag.move(to: 190)
        #expect(drag.target == 2)
    }
}

@Suite("Ordenar: desplazar al llegar al borde")
struct ReorderDragScrollTests {
    @Test("si caben todas, no se desplaza")
    func fits() {
        var drag = drag(10, lifting: 0, finger: 105)
        drag.move(to: 199)
        #expect(drag.scrollSpeed == 0)
    }

    @Test("si no caben, empieza con la levantada bajo el dedo, sin pasarse de los extremos")
    func startsUnderFinger() {
        #expect(drag(20, lifting: 10, finger: 155).center(of: 9) == 145)
        #expect(drag(20, lifting: 1, finger: 175).center(of: 0) == 105)
        #expect(drag(20, lifting: 18, finger: 115).center(of: 19) == 195)
    }

    @Test("cerca del borde se desplaza, más deprisa cuanto más cerca, y en medio no")
    func speed() {
        var drag = drag(20, lifting: 10, finger: 155)
        drag.move(to: 170)
        #expect(drag.scrollSpeed == 0)
        drag.move(to: 193)
        let near = drag.scrollSpeed
        drag.move(to: 198)
        #expect(near > 0)
        #expect(drag.scrollSpeed > near)
        drag.move(to: 260)
        #expect(drag.scrollSpeed == 10 * ReorderDrag<Int>.maxRowsPerSecond, "Fuera de la lista no corre más")
        drag.move(to: 102)
        #expect(drag.scrollSpeed < 0)
    }

    @Test("mantener pulsado junto al borde sin mover no desplaza")
    func holdDoesNotScroll() {
        #expect(drag(20, lifting: 10, finger: 199).scrollSpeed == 0)
    }

    @Test("desplazar con el dedo quieto cambia el puesto, hasta el final de la lista")
    func scrolls() {
        var drag = drag(20, lifting: 0, finger: 105)
        drag.move(to: 199)
        #expect(drag.target == 9)
        drag.scroll(elapsed: 0.1)
        #expect(drag.target > 9)
        drag.scroll(elapsed: 100)
        #expect(drag.target == 19)
        #expect(drag.scrollSpeed == 0, "Al final ya no hay más")
        drag.move(to: 101)
        drag.scroll(elapsed: 100)
        #expect(drag.target == 0)
    }
}
