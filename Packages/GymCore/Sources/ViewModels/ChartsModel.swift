import Application
import Domain
import Observation

/// Lo que queda de la pestaña Gráficas, solo porque `ProgressModel` aún lo abre: la sustituye la ficha
/// (`ExerciseModel`, #138). Se borra cuando Progreso deje de usarla (#137).
@MainActor
@Observable
public final class ChartsModel {
    public private(set) var selected: ExerciseID?
    private let app: AppModel
    private let clock: any Clock

    public init(app: AppModel, clock: any Clock) {
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }

    /// El ejercicio queda elegido si se hizo en los últimos seis meses.
    public func choose(_ exercise: ExerciseID) {
        let today = clock.today()
        if data.exercisesTrained(from: today.adding(months: -6), to: today).contains(exercise) { selected = exercise }
    }

    public var selectedName: String? { selected.map { data.catalog.name(of: $0) } }
}
