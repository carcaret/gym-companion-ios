import Domain
import Testing
import ViewModels

/// El descanso del iPhone (#133, el estado; la barra es de #135). Las reglas son las de `RestTimer`,
/// con sus propios tests.
@MainActor
@Suite("Descanso en el iPhone")
struct RestModelTests {
    /// Un reloj que se mueve a mano.
    private final class Time {
        var now: Duration = .seconds(100)
    }

    @Test("un toque lo empieza y otro lo para")
    func tap() {
        let time = Time()
        let model = RestModel(now: { time.now })
        #expect(model.state == .idle)
        model.tap()
        time.now += .seconds(30)
        #expect(model.state == .resting(.seconds(30)))
        model.tap()
        #expect(model.state == .idle)
    }

    @Test("al terminar el entreno vuelve a cero")
    func reset() {
        let time = Time()
        let model = RestModel(now: { time.now })
        model.tap()
        time.now += .seconds(95)
        #expect(model.state == .overdue(.seconds(95)))
        model.reset()
        #expect(model.state == .idle)
    }

    @Test("sin decirle la hora, cuenta con el reloj del sistema")
    func systemClock() {
        let model = RestModel()
        model.tap()
        #expect(model.state != .idle)
    }
}
