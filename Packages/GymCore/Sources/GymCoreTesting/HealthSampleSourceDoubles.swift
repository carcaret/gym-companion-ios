import Application
import Domain
import Synchronization

/// Doble de Salud: lo que hay, fijo y que se puede cambiar, o un fallo. Lo da entero, sin mirar
/// desde cuándo se pide: lo de antes lo quita `HealthRecord`.
public final class InMemoryHealthSampleSource: HealthSampleSource {
    private struct State {
        var reading: HealthReading
        var failure: HealthReadError?
        var reads: [LocalDate] = []
    }

    private let state: Mutex<State>

    public init(_ reading: HealthReading = HealthReading()) {
        state = Mutex(State(reading: reading))
    }

    /// Lo que hay en Salud.
    public var reading: HealthReading {
        get { state.withLock { $0.reading } }
        set { state.withLock { $0.reading = newValue } }
    }

    /// Las medidas sueltas que hay en Salud.
    public var samples: [HealthSample] {
        get { reading.samples }
        set { state.withLock { $0.reading.samples = newValue } }
    }

    /// Las veces que se ha leído.
    public var reads: Int { state.withLock { $0.reads.count } }

    /// Desde cuándo se pidió lo del día a día cada vez.
    public var trackingStarts: [LocalDate] { state.withLock { $0.reads } }

    /// Las siguientes lecturas fallan (`nil` = funcionan).
    public func fail(_ failure: HealthReadError?) {
        state.withLock { $0.failure = failure }
    }

    public func read(trackingSince trackingStart: LocalDate) async throws(HealthReadError) -> HealthReading {
        let (reading, failure) = state.withLock { state in
            state.reads.append(trackingStart)
            return (state.reading, state.failure)
        }
        if let failure { throw failure }
        return reading
    }
}
