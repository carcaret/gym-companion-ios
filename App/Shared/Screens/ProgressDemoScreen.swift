/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad de Progreso, para la app y sus
/// tests de interfaz.
enum ProgressDemoScreen: String, CaseIterable, Sendable {
    case progress = "progreso"
    case allExercises = "ejercicios"
    case catalog = "catalogo"
}

extension AccessibilityID {
    static let progressBody = "progress-body"
    static let allExercises = "all-exercises"
    static func allExercisesFilter(_ title: String) -> String { "all-exercises-filter-\(title)" }
    static func allExercisesRow(_ exercise: String) -> String { "all-exercises-\(exercise)" }
}
