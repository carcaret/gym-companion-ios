import Domain

/// Todas las pantallas que se empujan. `RootView` sabe pintarlas en cualquier pestaña: se abren con
/// `NavigationLink(value: AppRoute…)` o con `NavigationModel.open`. Ninguna entra con
/// `navigationDestination(isPresented:)`: al abrir otra encima, SwiftUI la quitaba, y volver de la ficha
/// no llevaba al entreno ni a la sesión (CI, 2026-12-28).
public enum AppRoute: Hashable, Sendable {
    /// La ficha de un ejercicio, con el color de la rutina desde la que se abre, si está en ella. Con
    /// `on`, en la sesión de ese día; sin él, en la del plan.
    case exercise(ExerciseID, from: RoutineID?, on: LocalDate? = nil)
    case allExercises
    case catalog
    /// El entreno en curso, encima de Entrenar. Lo pone y lo quita `NavigationModel.showWorkout`.
    case workout
    /// El detalle de una sesión, desde el Historial o desde la ficha de un ejercicio.
    case session(LocalDate)
    /// Las series de un grupo muscular, semana a semana y por ejercicio; `nil`, los ejercicios sin grupo.
    case group(MuscleGroup?)
    /// El resumen de un mes.
    case month(YearMonth)
}
