/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad de Progreso, para la app y sus
/// tests de interfaz.
enum ProgressDemoScreen: String, CaseIterable, Sendable {
    case progress = "progreso"
    /// Un grupo con trabajo directo e indirecto.
    case group = "grupo"
    case allExercises = "ejercicios"
    case catalog = "catalogo"
}

extension AccessibilityID {
    static let progressBody = "progress-body"
    static func groupWeek(_ index: Int) -> String { "group-week-\(index)" }
    static func groupExercise(_ exercise: String) -> String { "group-exercise-\(exercise)" }
    static let allExercises = "all-exercises"
    static func allExercisesFilter(_ title: String) -> String { "all-exercises-filter-\(title)" }
    static func allExercisesRow(_ exercise: String) -> String { "all-exercises-\(exercise)" }
}
