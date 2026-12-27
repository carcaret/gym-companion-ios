import Application
import Domain

/// Doble de la actividad en vivo: lo que hay a la vista y las veces que se ha creado. Con `canCreate` a
/// `false`, como con la app en segundo plano: solo se pone al día o se quita la que ya hay.
@MainActor
public final class FakeWorkoutActivity: WorkoutActivity {
    public var canCreate = true
    public private(set) var glance: WorkoutGlance?
    public private(set) var creations = 0
    /// La que dejó la app antes de cerrarse.
    private var leftover: ShownWorkoutActivity?

    public init(leftover: ShownWorkoutActivity? = nil) {
        self.leftover = leftover
    }

    public var shown: ShownWorkoutActivity? {
        glance.map { ShownWorkoutActivity(date: $0.date, times: $0.times) } ?? leftover
    }

    public func show(_ new: WorkoutGlance?) async {
        if let new, shown?.date != new.date {
            guard canCreate else { return remove() }
            creations += 1
        }
        leftover = nil
        glance = new
    }

    /// iOS la quita a las 8 horas.
    public func remove() {
        leftover = nil
        glance = nil
    }
}
