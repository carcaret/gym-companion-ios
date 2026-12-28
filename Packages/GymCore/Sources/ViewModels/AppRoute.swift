import Domain

/// Las pantallas que se empujan desde más de un sitio. `RootView` sabe pintarlas en cualquier pestaña:
/// se abren con `NavigationLink(value: AppRoute…)` o con `NavigationModel.open`. Lo que solo empuja una
/// pantalla (el detalle de una sesión, el entreno en curso) lo lleva su modelo.
public enum AppRoute: Hashable, Sendable {
    /// La ficha de un ejercicio, con el color de la rutina desde la que se abre, si está en ella.
    case exercise(ExerciseID, from: RoutineID?)
    case allExercises
    case catalog
    /// Una sesión del Historial, abierta desde la ficha de un ejercicio: se vuelve a la ficha.
    case session(LocalDate)
    /// El resumen de un mes.
    case month(YearMonth)
}
