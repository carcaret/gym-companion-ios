import Domain

/// Puerto: desde el reloj, mandar al iPhone las reps cambiadas allí (#156; en Apple, WatchConnectivity). Si
/// el iPhone no está a tiro, las recibe cuando vuelva.
public protocol RepsPublisher: Sendable {
    func publish(_ change: RepsChange)
}
