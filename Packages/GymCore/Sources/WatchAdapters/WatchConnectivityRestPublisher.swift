#if canImport(WatchConnectivity) && (os(iOS) || os(watchOS))
import Adapters
import Application
import Domain
import WatchConnectivity

/// El descanso, de un aparato al otro (vale igual en el iPhone y en el reloj). Solo por `sendMessage` y si
/// el otro está a tiro: nada se queda en cola, porque un descanso que llega tarde no sirve. Con la app de
/// antes en el otro, no pasa nada: no lo lee.
public struct WatchConnectivityRestPublisher: RestPublisher {
    public init() {}

    public func publish(_ change: RestChange) {
        let session = WCSession.default
        guard WCSession.isSupported(), session.activationState == .activated, session.isReachable,
              let data = try? RestChangeCoding.encode(change) else {
            HealthLog.logger.notice("Descanso: el otro aparato no está a tiro")
            return
        }
        session.sendMessage([WatchContext.restKey: data], replyHandler: nil) { error in
            HealthLog.logger.error("Descanso: \(String(describing: error), privacy: .public)")
        }
    }

    /// El cambio que trae un mensaje. Lo que no se puede leer (p. ej. de una versión más nueva de la
    /// app) se ignora. En el registro queda lo que ha tardado, con la diferencia entre las dos horas.
    static func change(in message: [String: Any]) -> RestChange? {
        guard let data = message[WatchContext.restKey] as? Data, let change = try? RestChangeCoding.decode(data) else { return nil }
        let delay = Int((SystemClock().now() - change.changedAt) / .milliseconds(1))
        let name = change.startedAt == nil ? "parado" : "empezado"
        HealthLog.logger.notice("Descanso \(name, privacy: .public): recibido a los \(delay, privacy: .public) ms")
        return change
    }
}
#endif
