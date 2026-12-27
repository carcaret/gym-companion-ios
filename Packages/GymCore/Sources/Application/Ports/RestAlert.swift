/// Puerto: la vibración de este aparato cuando se cumple el descanso. Se programa al empezarlo, para que
/// en el reloj llegue aunque la pantalla esté apagada. Vibra solo uno de los dos (`RestChange.watchAlerts`).
@MainActor
public protocol RestAlert: AnyObject {
    /// Vibra dentro de `delay`; sustituye a la que hubiera programada.
    func schedule(after delay: Duration)
    /// Quita la que hubiera programada.
    func cancel()
}
