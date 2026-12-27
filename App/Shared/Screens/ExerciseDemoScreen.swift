/// Las pantallas de demo (`-pantalla`) de la ficha de un ejercicio, para la app y sus tests de interfaz.
enum ExerciseDemoScreen: String, CaseIterable, Sendable {
    case exercise = "ficha"
    /// La de uno que ya no está en ninguna rutina: sin color de día.
    case former = "ficha-antiguo"
}
