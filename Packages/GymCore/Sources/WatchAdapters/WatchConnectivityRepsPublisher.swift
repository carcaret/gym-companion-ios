#if canImport(WatchConnectivity) && os(watchOS)
import Adapters
import Application
import Domain

/// En el reloj: manda al iPhone las reps cambiadas allí (`PhoneRequest`: con el iPhone lejos, en cola). Si
/// llegan dos veces, la segunda no cambia nada.
public struct WatchConnectivityRepsPublisher: RepsPublisher {
    public init() {}

    public func publish(_ change: RepsChange) {
        guard let data = try? RepsChangeCoding.encode(change) else { return }
        PhoneRequest.send([WatchContext.repsKey: data], name: "Reps \(change.exercise.rawValue)")
    }
}
#endif
