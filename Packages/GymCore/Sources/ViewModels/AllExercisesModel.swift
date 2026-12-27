import Domain
import Observation
import Presentation

/// Todos los ejercicios con historial, también los que ya no están en ninguna rutina
/// (`AppRoute.allExercises`): de momento, la lista (#137).
@MainActor
@Observable
public final class AllExercisesModel {
    public struct Row: Hashable, Sendable, Identifiable {
        public var id: ExerciseID { exerciseID }
        public let exerciseID: ExerciseID
        public let name: String
        public let group: MuscleGroup?
        /// El color de su primera rutina; sin rutina, ninguno.
        public let day: RoutineTint?
    }

    private let app: AppModel

    public init(app: AppModel) {
        self.app = app
    }

    private var data: TrainingData { app.current }

    public var rows: [Row] {
        let trained = Set(data.history.flatMap(\.logs).map(\.exerciseID))
        return data.catalog.sortedByName(trained).map { id in
            Row(exerciseID: id, name: data.catalog.name(of: id), group: data.catalog[id]?.group,
                day: RoutineTint.of(exercise: id, from: nil, in: data.routines))
        }
    }
}
