import Application
import Domain
import Observation
import Presentation

/// La ficha de un ejercicio, que se abre desde Entrenar, Progreso y Todos los ejercicios
/// (`AppRoute.exercise`): de momento, la cabecera y las gráficas de toda su historia (#138).
@MainActor
@Observable
public final class ExerciseModel {
    public let exercise: ExerciseID
    /// La rutina desde la que se abre, si se abre desde una.
    private let routine: RoutineID?
    private let app: AppModel
    private let clock: any Clock
    private let showSession: @MainActor (LocalDate) -> Void

    /// `openSession`: abrir en el Historial la sesión de un día, que está en otra pestaña.
    public init(exercise: ExerciseID, from routine: RoutineID?, app: AppModel, clock: any Clock,
                openSession: @escaping @MainActor (LocalDate) -> Void) {
        self.exercise = exercise
        self.routine = routine
        self.app = app
        self.clock = clock
        showSession = openSession
    }

    private var data: TrainingData { app.current }

    public var name: String { data.catalog.name(of: exercise) }
    public var group: MuscleGroup? { data.catalog[exercise]?.group }
    public var groupName: String { GroupText.name(group) }
    /// El color de la pantalla: el del día desde el que se abre; sin rutina, neutro.
    public var day: RoutineTint? { RoutineTint.of(exercise: exercise, from: routine, in: data.routines) }

    /// 1RM estimado y peso desde la primera sesión; las que no tengan ningún punto no salen.
    public var charts: [ChartsModel.Chart] {
        let today = clock.today()
        let start = data.history.map(\.date).min() ?? today
        let series = data.history.chartSeries(for: [exercise], from: start, to: today)
        return [
            series.e1RM.first.map { ChartsModel.Chart(label: ChartsText.e1rmLabel, axisTitle: ChartsText.e1rmAxis, points: $0.points) },
            series.weight.first.map { ChartsModel.Chart(label: ChartsText.weightLabel, axisTitle: ChartsText.weightAxis, points: $0.points) },
        ].compactMap(\.self)
    }

    /// Una de sus sesiones, en el Historial.
    public func openSession(_ date: LocalDate) {
        showSession(date)
    }
}
