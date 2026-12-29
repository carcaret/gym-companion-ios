/// El descanso entre series. Un toque lo empieza (cuenta desde cero); otro toque, mientras
/// cuenta, lo para y lo deja a cero. Al cumplir `alertAfter` vibra y sigue contando; al llegar a
/// `resetAfter` vuelve solo a cero. No se guarda en ningún sitio.
///
/// Se mide en un tiempo que solo avanza (en el reloj, lo que lleva la sesión de Salud), no con la hora del
/// sistema. Compartirlo entre el reloj y el iPhone es cosa de `SharedRest`.
public struct RestTimer: Hashable, Sendable {
    /// Cuándo vibra: el descanso cumplido.
    public static let alertAfter: Duration = .seconds(90)
    /// Cuándo vuelve solo a cero.
    public static let resetAfter: Duration = .seconds(150)

    public enum State: Hashable, Sendable {
        /// A cero: no cuenta hasta el siguiente toque.
        case idle
        /// Contando, aún sin cumplir.
        case resting(Duration)
        /// Cumplido: sigue contando hasta `resetAfter`.
        case overdue(Duration)

        /// Cuánto se ha cumplido, 0…1.
        public var progress: Double {
            switch self {
            case .idle: 0
            case .resting(let elapsed): elapsed / RestTimer.alertAfter
            case .overdue: 1
            }
        }
    }

    /// En qué momento del entreno empezó, si se ha tocado.
    private var startedAt: Duration?

    public init() {}

    public func state(at now: Duration) -> State {
        guard let startedAt else { return .idle }
        let elapsed = now - startedAt
        guard elapsed >= .zero, elapsed < Self.resetAfter else { return .idle }
        return elapsed < Self.alertAfter ? .resting(elapsed) : .overdue(elapsed)
    }

    public func isRunning(at now: Duration) -> Bool {
        state(at: now) != .idle
    }

    /// A cero, empieza; contando, se para y vuelve a cero.
    public mutating func tap(at now: Duration) {
        if isRunning(at: now) { stop() } else { start(at: now) }
    }

    /// Empieza a contar desde `start`, cuente o no.
    mutating func start(at start: Duration) {
        startedAt = start
    }

    /// Vuelve a cero, cuente o no.
    mutating func stop() {
        startedAt = nil
    }
}
