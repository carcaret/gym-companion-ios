import Domain

/// Puerto: la actividad en vivo del entreno, en la pantalla de bloqueo y en la Dynamic Island (#142). La
/// pinta el sistema, así que sigue a la vista con la app dormida o cerrada.
@MainActor
public protocol WorkoutActivity: AnyObject {
    /// La que hay a la vista, también la que dejó la app antes de que iOS la cerrara; `nil` si no hay.
    var shown: ShownWorkoutActivity? { get }

    /// Enseña `glance`: crea la actividad si no la hay y la quita con `nil`. iOS solo deja crearla con la
    /// app delante; si no puede, no pasa nada y se crea la próxima vez que se llame. La que el usuario quita
    /// deslizando no vuelve a salir en ese entreno.
    func show(_ glance: WorkoutGlance?) async
}

/// De qué entreno es la actividad que hay a la vista y desde cuándo cuentan sus tiempos.
public struct ShownWorkoutActivity: Hashable, Sendable {
    public let date: LocalDate
    public let times: WorkoutGlance.Times

    public init(date: LocalDate, times: WorkoutGlance.Times) {
        self.date = date
        self.times = times
    }
}
