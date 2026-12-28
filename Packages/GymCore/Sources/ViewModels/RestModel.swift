import Domain
import Observation

/// El descanso entre series en el iPhone, con las reglas del reloj (`RestTimer`). No se guarda en ningún
/// sitio ni depende del entreno; la pantalla lo pinta cada segundo con `state` (#135).
@MainActor
@Observable
public final class RestModel {
    private var timer = RestTimer()
    /// Un tiempo que solo avanza, también con el iPhone bloqueado: la hora del sistema puede cambiar.
    private let now: @MainActor () -> Duration

    public init(now: (@MainActor () -> Duration)? = nil) {
        let start = ContinuousClock.now
        self.now = now ?? { start.duration(to: .now) }
    }

    public var state: RestTimer.State { timer.state(at: now()) }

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
        timer.tap(at: now())
    }

    /// Como si se hubiera empezado hace `elapsed`.
    public func start(elapsed: Duration = .zero) {
        reset()
        timer.tap(at: now() - elapsed)
    }

    /// A cero, cuente o no (al terminar el entreno).
    public func reset() {
        timer = RestTimer()
    }
}
