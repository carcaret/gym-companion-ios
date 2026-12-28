import Application
import Domain
import Observation
import Presentation

/// La pestaña Progreso (`views/estadisticas.js` de la PWA): cuántas series recibe cada grupo muscular en
/// las últimas 8 semanas, en el dibujo del cuerpo y en barras, y cómo va cada ejercicio de las rutinas,
/// que abre su ficha (#137).
@MainActor
@Observable
public final class ProgressModel {
    public static let weeks = ProgressWindow.weeks

    public struct ExerciseRow: Hashable, Sendable, Identifiable {
        public var id: ExerciseID { exerciseID }
        public let exerciseID: ExerciseID
        public let name: String
        public let group: MuscleGroup?
        /// El color de su primera rutina.
        public let day: RoutineTint?
        /// "18 kg"; sin peso, o si la frase ya lo dice, nada.
        public let weight: String?
        public let phrase: String
        /// Debajo de la frase de un estancado: "1.ª serie 11 → 12 · última 8 → 6", si cambió alguna.
        public let setsChange: String?
        public let status: ProgressStatus
        /// Lo que abre al tocarla: su ficha.
        public var route: AppRoute { .exercise(exerciseID, from: nil) }
    }

    /// Una línea del desglose de un grupo: "Remo" y "12 · 4" (series · sesiones), o sus series
    /// indirectas.
    public struct GroupDetail: Hashable, Sendable {
        public let name: String
        public let value: String
    }

    public struct GroupRow: Hashable, Sendable, Identifiable {
        public var id: String { name }
        public let name: String
        /// Series por semana, directas e indirectas, en la escala de `scale`.
        public let directPerWeek: Double
        public let indirectPerWeek: Double
        /// "12,8": las dos juntas.
        public let perWeek: String
        public let exercises: [GroupDetail]
        public let indirect: [GroupDetail]
        public let isOpen: Bool
    }

    /// La tarjeta Ejercicios enseña todo, no solo los estancados.
    public private(set) var isExpanded = false
    private var openGroups: Set<String> = []

    private let app: AppModel
    private let clock: any Clock

    public init(app: AppModel, clock: any Clock) {
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }

    // MARK: - Ejercicios

    /// Los ejercicios de las rutinas (sin repetir), estancados primero y sin recorrido al final.
    public var allRows: [ExerciseRow] {
        return data.progressRows(for: data.routines.allExerciseIDs, anchor: clock.today(), weeks: Self.weeks).map { progress in
            ExerciseRow(
                exerciseID: progress.exerciseID, name: data.catalog.name(of: progress.exerciseID),
                group: data.catalog[progress.exerciseID]?.group,
                day: RoutineTint.of(exercise: progress.exerciseID, from: nil, in: data.routines),
                weight: ProgressText.weight(progress), phrase: ProgressText.phrase(progress),
                setsChange: progress.setsChange.map(ProgressText.setsChange), status: progress.status
            )
        }
    }

    /// Si hay algo que comparar: con todo sin recorrido (o sin entrenos), la pantalla dice cuál es el
    /// siguiente paso (repaso de la HIG, 2026-10-28).
    public var hasProgress: Bool {
        allRows.contains { $0.status != .noTrack }
    }

    /// Plegada, solo los estancados (que responden "¿qué toco?"); desplegada, todos.
    public var visibleRows: [ExerciseRow] {
        isExpanded ? allRows : allRows.filter { $0.status == .stalled }
    }

    public var exercisesSubtitle: String {
        let rows = allRows
        return ProgressText.exercisesSubtitle(stalled: rows.filter { $0.status == .stalled }.count, total: rows.count,
                                           progressing: rows.filter { $0.status == .progressing }.count)
    }

    public func toggleExpanded() {
        isExpanded.toggle()
    }

    /// Cuántos hay en Todos los ejercicios: los que tienen historial.
    public var trainedCount: Int { data.history.latestSessions().count }

    // MARK: - Grupos

    /// La ventana, para las cuentas por semana.
    private var weeks: Double { Double(Self.weeks) }

    private var groupSets: [GroupSets] { data.groupSets(anchor: clock.today(), weeks: Self.weeks) }

    /// De más a menos series. Las barras van en series por semana; el desglose, en las de toda la
    /// ventana, con sus sesiones.
    public var groups: [GroupRow] {
        groupSets.map { group in
            let name = GroupText.name(group.group)
            return GroupRow(
                name: name, directPerWeek: Double(group.sets) / weeks, indirectPerWeek: group.indirectSets / weeks,
                perWeek: ProgressText.perWeek(group.totalPerWeek(weeks: weeks)),
                exercises: group.exercises.map { GroupDetail(name: $0.name, value: ProgressText.setsAndSessions(sets: $0.sets, sessions: $0.sessions)) },
                indirect: group.indirect.map { GroupDetail(name: $0.name, value: ProgressText.indirectSets($0.sets)) },
                isOpen: openGroups.contains(name)
            )
        }
    }

    /// La franja de referencia, en series por semana.
    public var referenceBand: ClosedRange<Int> { GroupSets.weeklyReferenceRange }

    /// Escala absoluta compartida por todas las barras, en series por semana (si cada barra se
    /// escalara a su manera, la franja caería en un sitio distinto en cada una y no significaría nada).
    public var scale: Double { GroupSets.scale(of: groupSets, weeks: weeks) }

    // El dibujo del cuerpo, encima de las barras.

    /// Con cuánto color va cada grupo, en la misma escala que las barras.
    public var bodyLevels: [MuscleGroup: Double] { BodyMap.levels(of: groupSets, weeks: weeks) }

    /// Lo que dice VoiceOver del dibujo; sin nada que pintar, no hay dibujo.
    public var bodyDescription: String? { ProgressText.bodySummary(groupSets, weeks: weeks) }

    /// Los ejercicios que cuentan en las barras y no están en el dibujo, si hay alguno.
    public var withoutGroupNotice: String? {
        let count = groupSets.filter { !BodyMap.draws($0.group) }.reduce(0) { $0 + $1.exercises.count }
        return count > 0 ? ProgressText.withoutGroup(count) : nil
    }

    public func toggleGroup(_ name: String) {
        openGroups.toggle(name)
    }
}
