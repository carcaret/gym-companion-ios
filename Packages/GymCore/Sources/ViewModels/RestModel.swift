import Application
import Domain
import Observation

/// El descanso entre series en el iPhone, el mismo que el del reloj (`SharedRest`, #141): lo que se toca
/// aquí se le manda y lo que se toca allí llega a `receive`. Sin reloj a tiro, funciona solo. No se guarda
/// en ningún sitio y acaba con el entreno; la pantalla lo pinta cada segundo con `state` (#135).
@MainActor
@Observable
public final class RestModel {
    private var rest = SharedRest()
    /// Si había un entreno en curso en lo último que llegó a `follow`.
    private var hasWorkout = false
    private let clock: any Clock
    /// Manda al reloj los cambios del descanso. `nil` sin reloj (la demo).
    private let publisher: (any RestPublisher)?
    /// La vibración del iPhone, para cuando el reloj no está entrenando. `nil` en la demo.
    private let alert: (any RestAlert)?
    /// Un tiempo que solo avanza, también con el iPhone bloqueado: la hora del sistema puede cambiar.
    private let now: @MainActor () -> Duration

    public init(clock: any Clock, publisher: (any RestPublisher)? = nil, alert: (any RestAlert)? = nil,
                now: (@MainActor () -> Duration)? = nil) {
        self.clock = clock
        self.publisher = publisher
        self.alert = alert
        let start = ContinuousClock.now
        self.now = now ?? { start.duration(to: .now) }
    }

    public var state: RestTimer.State { rest.state(at: now()) }

    /// La hora en que empezó, para la pantalla de bloqueo, que cuenta sola; `nil` a cero.
    var startedAt: Moment? { rest.startedAt(at: now()) }

    /// Lo que lleva del descanso, 0…1: lleno al cumplirse.
    public var progress: Double {
        switch state {
        case .idle: 0
        case .resting(let elapsed): elapsed / RestTimer.alertAfter
        case .overdue: 1
        }
    }

    /// A cero, empieza; contando, se para y vuelve a cero.
    public func tap() {
        publish(rest.tap(at: now(), moment: clock.now()))
    }

    /// Como si se hubiera empezado hace `elapsed`.
    public func start(elapsed: Duration = .zero) {
        publish(rest.start(elapsed: elapsed, at: now(), moment: clock.now()))
    }

    /// A cero, si cuenta.
    public func reset() {
        guard rest.isRunning(at: now()) else { return }
        publish(rest.stop(moment: clock.now()))
    }

    /// Un cambio hecho en el reloj, o el aviso de que vibra él con lo empezado aquí. No se contesta.
    public func receive(_ change: RestChange) {
        guard rest.apply(change, at: now(), moment: clock.now()) else { return }
        scheduleAlert(onWatch: change.watchAlerts)
    }

    /// Cada cambio de los datos (`AppModel`): cuando deja de haber un entreno en curso, se termine donde se
    /// termine, acaba el descanso.
    func follow(_ data: TrainingData?) {
        let hadWorkout = hasWorkout
        hasWorkout = data?.activeWorkout(on: clock.today()) != nil
        if hadWorkout, !hasWorkout { reset() }
    }

    /// Hasta que el reloj diga que vibra él, vibra el iPhone: el reloj puede no estar entrenando o no
    /// haberlo recibido.
    private func publish(_ change: RestChange) {
        publisher?.publish(change)
        scheduleAlert(onWatch: false)
    }

    private func scheduleAlert(onWatch: Bool) {
        if !onWatch, let delay = rest.timeToAlert(at: now()) {
            alert?.schedule(after: delay)
        } else {
            alert?.cancel()
        }
    }
}
