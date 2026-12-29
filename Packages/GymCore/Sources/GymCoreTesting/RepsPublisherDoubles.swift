import Application
import Domain
import Synchronization

/// Doble de mandar al iPhone las reps cambiadas en el reloj: guarda lo mandado.
public final class RecordingRepsPublisher: RepsPublisher {
    private let published = Mutex<[RepsChange]>([])

    public init() {}

    public var changes: [RepsChange] { published.withLock { $0 } }

    public func publish(_ change: RepsChange) {
        published.withLock { $0.append(change) }
    }
}
