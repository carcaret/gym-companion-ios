/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad de la ficha de un ejercicio,
/// para la app y sus tests de interfaz.
enum ExerciseDemoScreen: String, CaseIterable, Sendable {
    case exercise = "ficha"
    /// La de uno que ya no está en ninguna rutina: sin color de día.
    case former = "ficha-antiguo"
    /// Uno que no llega al objetivo desde hace semanas: el punto, por encima de las barras.
    case short = "ficha-le-faltan-reps"
    /// Con dos años de sesiones.
    case long = "ficha-larga"
    /// Con una sola sesión, sin peso.
    case single = "ficha-una-sesion"
    /// De uno que no se ha hecho nunca.
    case never = "ficha-sin-sesiones"
}

extension AccessibilityID {
    static let exerciseChart = "exercise-chart"
    static let exerciseRecent = "exercise-recent"
    static let exerciseRecentTitle = "exercise-recent-title"
    /// `weight`, `totalReps` o `e1RM`.
    static func exerciseMeasure(_ measure: String) -> String { "exercise-measure-\(measure)" }
    static let exerciseSessionPrefix = "exercise-session-"
    static func exerciseSession(_ isoDate: String) -> String { exerciseSessionPrefix + isoDate }
}
