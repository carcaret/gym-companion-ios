import Domain
import Foundation

/// Lo que se lee en la pantalla de bloqueo y en la Dynamic Island durante el entreno (#142). Viaja a la
/// extensión que lo pinta, que solo elige con `clock` y `restAction` si el descanso ya ha pasado.
public struct WorkoutActivityContent: Codable, Hashable, Sendable {
    /// Un tiempo que cuenta solo hacia arriba.
    public struct Clock: Hashable, Sendable {
        /// Desde que empieza hasta donde deja de contar.
        public let interval: ClosedRange<Date>
        /// Lo que tarda en llenarse la barra: solo la tiene el descanso.
        public let fill: ClosedRange<Date>?
    }

    /// "Día 1".
    public let title: String
    public let day: RoutineTint?
    /// El ejercicio en el que se está o, si no se sabe, el día.
    public let heading: String
    /// "60 kg · 10·10·8".
    public let detail: String
    public let times: WorkoutGlance.Times

    public init(_ glance: WorkoutGlance) {
        title = RoutineText.shortName(glance.routineName)
        day = RoutineTint.of(glance.routineID, in: glance.routineOrder)
        heading = glance.exercise?.name ?? title
        detail = glance.exercise.map { $0.log.skipped ? WatchText.skipped : LogText.summary($0.log) } ?? WorkoutText.inProgress
        times = glance.times
    }

    /// Cuándo vuelve solo a cero el descanso: a partir de ahí, lo que se enseña ya no vale (`restIsOver`).
    public var restEnds: Date? {
        times.restStartedAt.map { Date($0 + RestTimer.resetAfter) }
    }

    public func isResting(restIsOver: Bool) -> Bool {
        times.restStartedAt != nil && !restIsOver
    }

    /// El descanso, si lo hay; si no, el entreno. `nil` si no se sabe cuándo empezó.
    public func clock(restIsOver: Bool) -> Clock? {
        if let start = times.restStartedAt, !restIsOver {
            return Clock(interval: Self.interval(from: start, lasting: RestTimer.resetAfter),
                         fill: Self.interval(from: start, lasting: RestTimer.alertAfter))
        }
        return times.workoutStartedAt.map { Clock(interval: Self.interval(from: $0, lasting: Self.longestActivity), fill: nil) }
    }

    public func restAction(restIsOver: Bool) -> String {
        isResting(restIsOver: restIsOver) ? WorkoutText.stopRest : WorkoutText.takeRest
    }

    /// Lo que deja iOS una actividad a la vista.
    private static let longestActivity: Duration = .seconds(8 * 3600)

    private static func interval(from start: Moment, lasting duration: Duration) -> ClosedRange<Date> {
        Date(start)...Date(start + duration)
    }
}

private extension Date {
    init(_ moment: Moment) {
        self.init(timeIntervalSince1970: Double(moment.millisecondsSinceEpoch) / 1000)
    }
}
