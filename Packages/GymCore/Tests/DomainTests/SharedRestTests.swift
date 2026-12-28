import Domain
import Testing

// El descanso compartido entre el reloj y el iPhone (#141). Cada aparato lo mide con su tiempo; entre
// ellos viaja la hora en que empezó. Las reglas de 1:30 y 2:30 son las de `RestTimer`.

@Suite("Descanso compartido")
struct SharedRestTests {
    /// Una hora cualquiera, y la misma en el tiempo de cada aparato.
    private let noon = Moment(millisecondsSinceEpoch: 1_798_455_600_000)

    /// Un aparato, con su descanso, cuándo empezó a contar su tiempo y lo que adelanta su hora.
    private final class Device {
        var rest = SharedRest()
        let base: Duration
        let skew: Duration

        init(base: Duration, skew: Duration = .zero) {
            self.base = base
            self.skew = skew
        }

        func state(_ seconds: Int) -> RestTimer.State { rest.state(at: base + .seconds(seconds)) }
        func tap(_ seconds: Int, from noon: Moment) -> RestChange {
            rest.tap(at: base + .seconds(seconds), moment: noon + .seconds(seconds) + skew)
        }
        @discardableResult
        func apply(_ change: RestChange, _ seconds: Int, from noon: Moment) -> Bool {
            rest.apply(change, at: base + .seconds(seconds), moment: noon + .seconds(seconds) + skew)
        }
    }

    private let phone = Device(base: .seconds(50_000))
    private let watch = Device(base: .seconds(600))

    @Test("lo empezado en uno cuenta lo mismo en el otro, cada uno con su tiempo")
    func starts() {
        let change = phone.tap(0, from: noon)
        #expect(change.startedAt == noon)
        #expect(watch.apply(change, 1, from: noon))
        #expect(phone.state(30) == .resting(.seconds(30)))
        #expect(watch.state(30) == .resting(.seconds(30)))
        #expect(watch.state(95) == .overdue(.seconds(95)))
        #expect(watch.state(150) == .idle)
    }

    @Test("lo parado en uno se para en el otro")
    func stops() {
        watch.apply(phone.tap(0, from: noon), 0, from: noon)
        let stop = watch.tap(40, from: noon)
        #expect(stop.startedAt == nil)
        #expect(phone.apply(stop, 41, from: noon))
        #expect(phone.state(41) == .idle)
    }

    @Test("empezado antes de que el entreno del reloj se empezara a medir, también cuenta")
    func startedBeforeRecording() {
        let watch = Device(base: .zero)
        let change = phone.tap(0, from: noon)
        watch.rest.apply(change, at: .seconds(2), moment: noon + .seconds(40))
        #expect(watch.rest.state(at: .seconds(2)) == .resting(.seconds(40)))
    }

    @Test("tocar en los dos a la vez: manda el último y los dos acaban igual")
    func bothAtOnce() {
        let first = phone.tap(0, from: noon)
        let second = watch.tap(1, from: noon)
        #expect(!watch.apply(first, 2, from: noon))
        #expect(phone.apply(second, 2, from: noon))
        #expect(phone.state(10) == .resting(.seconds(9)))
        #expect(watch.state(10) == .resting(.seconds(9)))
    }

    @Test("a la misma milésima, uno lo empieza y otro lo para: queda parado en los dos")
    func tie() {
        let start = RestChange(startedAt: noon, changedAt: noon)
        let stop = RestChange(startedAt: nil, changedAt: noon)
        for order in [[start, stop], [stop, start]] {
            var rest = SharedRest()
            for change in order { rest.apply(change, at: .zero, moment: noon) }
            #expect(rest.state(at: .seconds(5)) == .idle)
        }
    }

    @Test("lo mismo dos veces no cambia nada la segunda")
    func duplicate() {
        let change = phone.tap(0, from: noon)
        #expect(watch.apply(change, 0, from: noon))
        #expect(!watch.apply(change, 1, from: noon))
    }

    @Test("lo que llega con 2:30 o más se ignora")
    func late() {
        let start = RestChange(startedAt: noon, changedAt: noon)
        #expect(!watch.apply(start, 150, from: noon))
        #expect(watch.state(150) == .idle)
        #expect(watch.apply(start, 149, from: noon))
        #expect(watch.state(149) == .overdue(.seconds(149)))
    }

    @Test("el parar que llega tarde no para un descanso empezado después")
    func lateStop() {
        _ = watch.tap(20, from: noon)
        #expect(!watch.apply(RestChange(startedAt: nil, changedAt: noon), 30, from: noon))
        #expect(watch.state(30) == .resting(.seconds(10)))
    }

    @Test("una hora muy por delante tampoco vale: dejaría sin efecto todo lo de después")
    func farFuture() {
        let future = noon + .seconds(3600)
        #expect(!watch.apply(RestChange(startedAt: future, changedAt: future), 0, from: noon))
    }

    @Test("la hora en que empezó, mientras cuenta: la de aquí o la que llega")
    func startedAt() {
        #expect(phone.rest.startedAt(at: phone.base) == nil)
        let change = phone.rest.start(elapsed: .seconds(30), at: phone.base, moment: noon)
        #expect(phone.rest.startedAt(at: phone.base) == noon - .seconds(30))
        watch.apply(change, 1, from: noon)
        #expect(watch.rest.startedAt(at: watch.base + .seconds(1)) == noon - .seconds(30))
        #expect(watch.rest.startedAt(at: watch.base + .seconds(120)) == nil, "A 2:30 vuelve solo a cero")
        _ = phone.rest.stop(moment: noon + .seconds(2))
        #expect(phone.rest.startedAt(at: phone.base + .seconds(2)) == nil)
    }

    // MARK: - Relojes desfasados

    @Test("con la hora del otro 2 s por delante, empieza en cero, nunca en negativo")
    func skewedStart() {
        let phone = Device(base: .zero, skew: .seconds(2))
        #expect(watch.apply(phone.tap(0, from: noon), 0, from: noon))
        #expect(watch.state(0) == .resting(.zero))
        #expect(watch.rest.startedAt(at: watch.base) == noon)
        #expect(watch.state(10) == .resting(.seconds(10)))
    }

    @Test("lo que se toca aquí después de recibir algo manda, aunque la hora de aquí vaya por detrás")
    func skewedStop() {
        let phone = Device(base: .zero, skew: .seconds(2))
        watch.apply(phone.tap(0, from: noon), 0, from: noon)
        let stop = watch.tap(1, from: noon)
        #expect(phone.apply(stop, 1, from: noon))
        #expect(phone.state(1) == .idle)
        #expect(watch.state(1) == .idle)
    }

    @Test("y empezarlo otra vez en seguida cuenta desde que se toca")
    func skewedRestart() {
        let phone = Device(base: .zero, skew: .seconds(2))
        watch.apply(phone.tap(0, from: noon), 0, from: noon)
        watch.apply(phone.tap(1, from: noon), 1, from: noon)
        let start = watch.tap(2, from: noon)
        #expect(start.startedAt == noon + .seconds(2))
        #expect(watch.state(5) == .resting(.seconds(3)))
        #expect(phone.apply(start, 2, from: noon))
    }

    // MARK: - Quién vibra

    @Test("cuánto falta para vibrar: hasta 1:30, y nada a cero o ya cumplido")
    func timeToAlert() {
        #expect(phone.rest.timeToAlert(at: phone.base) == nil)
        _ = phone.tap(0, from: noon)
        #expect(phone.rest.timeToAlert(at: phone.base + .seconds(20)) == .seconds(70))
        #expect(phone.rest.timeToAlert(at: phone.base + .seconds(90)) == nil)
    }

    @Test("el reloj avisa de que vibra él con el mismo cambio, que vale una sola vez")
    func watchTakesAlert() {
        let start = phone.tap(0, from: noon)
        let taken = start.alertedByWatch()
        #expect(taken.watchAlerts)
        #expect(taken.startedAt == start.startedAt)
        #expect(phone.apply(taken, 1, from: noon))
        #expect(phone.state(10) == .resting(.seconds(10)))
        #expect(!phone.apply(taken, 2, from: noon))
        #expect(!phone.apply(start, 2, from: noon))
    }

    @Test("ese aviso, si el descanso ya se ha parado, no lo vuelve a empezar")
    func takenAfterStop() {
        let start = phone.tap(0, from: noon)
        _ = phone.tap(1, from: noon)
        #expect(!phone.apply(start.alertedByWatch(), 2, from: noon))
        #expect(phone.state(2) == .idle)
    }
}
