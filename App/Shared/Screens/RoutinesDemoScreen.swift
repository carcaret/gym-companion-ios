/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad de Entrenar, para la app y sus
/// tests de interfaz.
enum RoutinesDemoScreen: String, CaseIterable, Sendable {
    case routines = "rutinas"
    case day1 = "dia-1"
    case day2 = "dia-2"
    case day3 = "dia-3"
    /// Con un entreno en curso del que se ha salido sin terminarlo.
    case resume = "seguir"
}

extension AccessibilityID {
    static let resumeWorkout = "resume-workout"
}
