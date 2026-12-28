import Domain
import Observation
import Presentation

/// Todos los ejercicios con historial, también los que ya no están en ninguna rutina
/// (`AppRoute.allExercises`): lo último que se hizo de cada uno, con buscador y filtros (#137). Los que
/// no tienen historial están en el catálogo.
@MainActor
@Observable
public final class AllExercisesModel {
    public enum Filter: Hashable, Sendable {
        case routine(RoutineID)
        /// Los que ya no están en ninguna rutina.
        case former
    }

    public struct FilterOption: Hashable, Sendable, Identifiable {
        public var id: Filter { filter }
        public let filter: Filter
        /// "Día 1", "Antiguos".
        public let title: String
        /// El color de su rutina; el de los antiguos, ninguno.
        public let day: RoutineTint?
        public let isSelected: Bool
    }

    public struct Row: Hashable, Sendable, Identifiable {
        public var id: ExerciseID { exerciseID }
        public let exerciseID: ExerciseID
        public let name: String
        public let group: MuscleGroup?
        /// El color de la rutina del filtro; sin filtro, el de su primera rutina. Sin rutina, ninguno.
        public let day: RoutineTint?
        /// "60 kg"; sin peso, nada.
        public let weight: String?
        /// "10·10·8", las de la última vez.
        public let reps: String
        /// "Última vez, 5 mar 2026", solo en los antiguos.
        public let lastTime: String?
        /// La fila en una frase, para VoiceOver.
        public let spoken: String
        /// Lo que abre al tocarla: su ficha, con el color del filtro.
        public let route: AppRoute
    }

    /// Por qué no hay ninguna fila.
    public enum EmptyReason: Hashable, Sendable {
        /// Ninguno con historial, en total o en la rutina del filtro.
        case noHistory
        case noFormer
        /// La búsqueda no encuentra nada.
        case noMatches
    }

    public var query = ""
    /// Sin filtro, todos.
    public private(set) var filter: Filter?

    private let app: AppModel

    public init(app: AppModel) {
        self.app = app
    }

    private var data: TrainingData { app.current }

    // MARK: - Filtros

    /// Uno por rutina y, al final, los antiguos.
    public var filters: [FilterOption] {
        let ids = data.routines.map(\.id)
        let routines = data.routines.map { routine in
            option(.routine(routine.id), title: RoutineText.shortName(routine.name), day: RoutineTint.of(routine.id, in: ids))
        }
        return routines + [option(.former, title: ProgressText.former, day: nil)]
    }

    private func option(_ filter: Filter, title: String, day: RoutineTint?) -> FilterOption {
        FilterOption(filter: filter, title: title, day: day, isSelected: filter == self.filter)
    }

    /// Elegir un filtro; tocar el elegido lo quita.
    public func toggle(_ filter: Filter) {
        self.filter = filter == self.filter ? nil : filter
    }

    // MARK: - Lista

    /// Sin filtro, por nombre; los de una rutina, en su orden, y los antiguos, el más reciente primero.
    public var rows: [Row] {
        let former = Set(data.formerExercises().map(\.log.exerciseID))
        return sessions
            .filter { data.catalog.name(of: $0.log.exerciseID).matches(search: query) }
            .map { row($0, isFormer: former.contains($0.log.exerciseID)) }
    }

    /// "3 ejercicios", los que se ven.
    public var countText: String { ProgressText.count(rows.count) }

    /// Nada, si hay filas.
    public var emptyReason: EmptyReason? {
        guard rows.isEmpty else { return nil }
        guard sessions.isEmpty else { return .noMatches }
        return filter == .former ? .noFormer : .noHistory
    }

    /// La última sesión de cada ejercicio del filtro.
    private var sessions: [ExerciseSession] {
        let latest = data.history.latestSessions()
        switch filter {
        case nil: return data.catalog.sortedByName(Set(latest.keys)).compactMap { latest[$0] }
        case .routine(let id): return data.routines.filter { $0.id == id }.allExerciseIDs.compactMap { latest[$0] }
        case .former: return data.formerExercises()
        }
    }

    private func row(_ session: ExerciseSession, isFormer: Bool) -> Row {
        let log = session.log
        let id = log.exerciseID
        let name = data.catalog.name(of: id)
        let lastTime = isFormer ? ProgressText.lastTime(session.date) : nil
        return Row(
            exerciseID: id, name: name, group: data.catalog[id]?.group,
            day: RoutineTint.of(exercise: id, from: routine, in: data.routines),
            weight: log.weight > 0 ? LogText.weight(log.weight) : nil, reps: LogText.reps(log.seriesReps), lastTime: lastTime,
            spoken: ProgressText.spokenExercise(name, log: log, lastTime: lastTime), route: .exercise(id, from: routine)
        )
    }

    /// La rutina del filtro, si es de una.
    private var routine: RoutineID? {
        guard case .routine(let id) = filter else { return nil }
        return id
    }
}
