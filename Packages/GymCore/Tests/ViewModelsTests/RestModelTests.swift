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

    @Test("empezado hace un rato, también si ya estaba contando")
    func startElapsed() {
        let model = RestModel(now: { .seconds(5) })
        model.start(elapsed: .seconds(95))
        #expect(model.state == .overdue(.seconds(95)))
        model.start()
        #expect(model.state == .resting(.zero))
    }

    @Test("lo que lleva: a cero, un tercio a los 30 s y lleno al cumplirse")
    func progress() {
        let time = Time()
        let model = RestModel(now: { time.now })
        #expect(model.progress == 0)
        model.tap()
        time.now += .seconds(30)
        #expect(abs(model.progress - 1.0 / 3) < 0.0001)
        time.now += .seconds(60)
        #expect(model.progress == 1)
        time.now += .seconds(30)
        #expect(model.progress == 1)
        time.now += .seconds(30)
        #expect(model.progress == 0)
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
