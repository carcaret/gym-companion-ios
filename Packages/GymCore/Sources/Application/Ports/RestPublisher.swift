import Domain

/// Puerto: mandar al otro aparato (del iPhone al reloj, o al revés) un cambio del descanso, que es uno
/// solo (#141). Si no está a tiro se pierde, sin reintentarlo: un descanso que llega tarde no sirve.
public protocol RestPublisher: Sendable {
    func publish(_ change: RestChange)
}
