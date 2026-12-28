/// Las pantallas de demo (`-pantalla`) y los identificadores de accesibilidad del entreno en curso, para la
/// app y sus tests de interfaz.
enum WorkoutDemoScreen: String, CaseIterable, Sendable {
    case workout = "entreno"
    /// Un ejercicio abierto, con tres series y su nota.
    case open = "entreno-abierto"
    /// Seis series, dos más que la vez anterior, y un nombre largo.
    case sixSeries = "entreno-seis-series"
    /// Un ejercicio saltado, abierto.
    case skipped = "entreno-saltado"
    /// Con el descanso contando, y cuatro series.
    case resting = "descansando"
    /// Con el descanso cumplido, y cinco series.
    case overdue = "descanso-cumplido"
}

extension AccessibilityID {
    /// La barra de descanso.
    static let workoutRest = "workout-rest"
    /// La nota fija de un ejercicio.
    static let exerciseNote = "exercise-note"
    /// El campo del peso y el de una serie, mientras se teclea en ellos; antes, se toca `weight-field` o
    /// `series-N`.
    static let weightInput = "weight-input"
    static func seriesInput(_ index: Int) -> String { "series-input-\(index)" }
}
