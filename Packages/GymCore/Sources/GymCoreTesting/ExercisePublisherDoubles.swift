import Application
import Domain
import Synchronization

/// Doble de decir al iPhone en qué ejercicio se está: guarda lo mandado.
public final class RecordingExercisePublisher: ExercisePublisher {
    private let published = Mutex<[ExerciseOnWatch]>([])

    public init() {}

    public var exercises: [ExerciseOnWatch] { published.withLock { $0 } }

    public func publish(_ exercise: ExerciseOnWatch) {
        published.withLock { $0.append(exercise) }
    }
}
