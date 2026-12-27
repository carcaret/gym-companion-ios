import Application
import Domain
import Synchronization

/// Doble de mandar el descanso al otro aparato: guarda lo mandado.
public final class RecordingRestPublisher: RestPublisher {
    private let published = Mutex<[RestChange]>([])

    public init() {}

    public var changes: [RestChange] { published.withLock { $0 } }

    public func publish(_ change: RestChange) {
        published.withLock { $0.append(change) }
    }
}
