#if canImport(WatchConnectivity) && os(watchOS)
import Application
import Domain
import WatchConnectivity

/// En el reloj: dice al iPhone en qué ejercicio se está. Solo por `sendMessage`, como el descanso: en cola,
/// uno de antes podría llegar después del de ahora.
public struct WatchConnectivityExercisePublisher: ExercisePublisher {
    public init() {}

    public func publish(_ exercise: ExerciseOnWatch) {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated, session.isReachable else {
            HealthLog.logger.notice("Ejercicio: el iPhone no está a tiro")
            return
        }
        session.sendMessage([WatchContext.exerciseKey: exercise.exercise.rawValue, WatchContext.exerciseDayKey: exercise.day.iso],
                            replyHandler: nil) { error in
            HealthLog.logger.error("Ejercicio: \(String(describing: error), privacy: .public)")
        }
    }
}
#endif
