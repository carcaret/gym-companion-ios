/// Un cambio del descanso, lo que viaja entre el reloj y el iPhone (#141): cuándo empezó, o que no hay
/// descanso. No es una cuenta atrás: cada aparato calcula el tiempo.
public struct RestChange: Hashable, Sendable {
    /// Cuándo empezó el descanso; `nil`, no hay.
    public let startedAt: Moment?
    /// Cuándo se hizo el cambio: manda el último.
    public let changedAt: Moment
    /// Si de vibrar al cumplirse se encarga el reloj, que está entrenando.
    public let watchAlerts: Bool

    public init(startedAt: Moment?, changedAt: Moment, watchAlerts: Bool = false) {
        self.startedAt = startedAt
        self.changedAt = changedAt
        self.watchAlerts = watchAlerts
    }

    /// El mismo cambio, con el reloj encargado de vibrar.
    public func alertedByWatch() -> RestChange {
        RestChange(startedAt: startedAt, changedAt: changedAt, watchAlerts: true)
    }

    /// Si manda sobre `other`. Los dos aparatos tienen que decidir lo mismo, también a la misma milésima:
    /// ahí gana parar y, entre dos iguales, el que dice que vibra el reloj. Uno igual no manda.
    func supersedes(_ other: RestChange) -> Bool {
        if changedAt != other.changedAt { return changedAt > other.changedAt }
        if (startedAt == nil) != (other.startedAt == nil) { return startedAt == nil }
        return watchAlerts && !other.watchAlerts
    }

    /// Un cambio de hace más de lo que dura un descanso ya no sirve; tampoco uno con la hora igual de
    /// adelantada, que dejaría sin efecto todo lo que se tocara después.
    func isCurrent(at moment: Moment) -> Bool {
        let age = moment - changedAt
        return age < RestTimer.resetAfter && age > .zero - RestTimer.resetAfter
    }
}
