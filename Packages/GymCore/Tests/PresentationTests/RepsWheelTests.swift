import Presentation
import Testing

@Suite("La rueda de las reps del reloj")
struct RepsWheelTests {
    @Test("el mayor asoma por arriba y el menor por abajo")
    func neighbours() {
        let wheel = RepsWheel(position: 10)
        #expect(wheel.offset(of: 10) == 0)
        #expect(wheel.offset(of: 11) == -RepsWheel.rowHeight)
        #expect(wheel.offset(of: 9) == RepsWheel.rowHeight)
        #expect(wheel.scale(of: 10) == 1)
        #expect(wheel.scale(of: 11) == RepsWheel.edgeScale)
        #expect(wheel.scale(of: 8) == wheel.scale(of: 9))
    }

    @Test("sigue al dedo: hacia abajo suma, hacia arriba resta, y al soltar se queda en un número")
    func drag() {
        let wheel = RepsWheel(position: 10)
        #expect(wheel.dragged(by: RepsWheel.rowHeight).reps == 11)
        #expect(wheel.dragged(by: -2 * RepsWheel.rowHeight).reps == 8)
        #expect(wheel.dragged(by: RepsWheel.rowHeight * 0.4).settled == wheel)
        #expect(wheel.dragged(by: RepsWheel.rowHeight * 0.6).settled == RepsWheel(position: 11))
    }

    @Test("no se sale de 0 a 99, ni enseña lo que no hay")
    func limits() {
        #expect(RepsWheel(position: 0).dragged(by: -500).reps == 0)
        #expect(RepsWheel(position: 0).visible == [0, 1, 2])
        #expect(RepsWheel(position: 99).dragged(by: 500).reps == 99)
        #expect(RepsWheel(position: 99).visible == [97, 98, 99])
    }
}
