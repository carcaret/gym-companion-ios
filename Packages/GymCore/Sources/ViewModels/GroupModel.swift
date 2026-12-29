import Application
import Domain
import Observation
import Presentation

/// Un grupo muscular en su pantalla (`AppRoute.group`): sus series en cada una de las últimas 8 semanas y lo
/// que pone cada ejercicio, todo en series por semana, como en su barra de Progreso.
@MainActor
@Observable
public final class GroupModel {
    /// La barra de una semana.
    public struct WeekBar: Hashable, Sendable {
        /// La altura, 0…1, en la escala de todas.
        public let level: Double
        /// "13,5".
        public let sets: String
        /// "23/12": el primer día.
        public let dateLabel: String
        /// La que acaba hoy.
        public let isCurrent: Bool
        /// Para VoiceOver.
        public let spoken: String
    }

    public struct Weeks: Hashable, Sendable {
        /// De la más antigua a la de ahora.
        public let bars: [WeekBar]
        /// La altura del mínimo de la franja de referencia, 0…1.
        public let referenceLevel: Double
    }

    /// Lo que trabaja el grupo directamente o de forma indirecta.
    public struct Section: Hashable, Sendable {
        public let title: String
        /// "4,9": lo que suman los suyos, si hay otra sección.
        public let perWeek: String?
        public let exercises: [ExerciseRow]
    }

    public struct ExerciseRow: Hashable, Sendable, Identifiable {
        public var id: ExerciseID { exerciseID }
        public let exerciseID: ExerciseID
        public let name: String
        /// "2,6".
        public let perWeek: String
        /// El largo de su barra, 0…1: lo suyo frente al que más pone.
        public let share: Double
        public let isIndirect: Bool
        /// El color de su primera rutina.
        public let day: RoutineTint?
        /// La fila entera, para VoiceOver.
        public let spoken: String
        /// Lo que abre al tocarla: su ficha.
        public var route: AppRoute { .exercise(exerciseID, from: nil) }
    }

    public struct Page: Hashable, Sendable {
        /// "12,6 series por semana".
        public let perWeek: String
        public let weeks: Weeks
        /// Las que tienen algún ejercicio.
        public let sections: [Section]
    }

    public let group: MuscleGroup?
    private let app: AppModel
    private let clock: any Clock

    public init(group: MuscleGroup?, app: AppModel, clock: any Clock) {
        self.group = group
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }

    public var name: String { GroupText.name(group) }

    /// De una vez: las cuentas recorren todo el historial.
    public var page: Page {
        let sets = data.groupSets(anchor: clock.today()).first { $0.group == group }
        return Page(perWeek: ProgressText.setsPerWeek((sets?.totalSets ?? 0) / Self.weeks), weeks: weeks, sections: sets.map(sections) ?? [])
    }

    private static let weeks = Double(ProgressWindow.weeks)

    // MARK: - Las semanas

    private var weeks: Weeks {
        let weeks = data.weeklySets(of: group, anchor: clock.today())
        let reference = Double(GroupSets.weeklyReferenceRange.lowerBound)
        // Que el mínimo quepa siempre: sin él, una semana floja llenaría la gráfica.
        let top = max(weeks.map(\.sets).max() ?? 0, reference)
        return Weeks(
            bars: weeks.enumerated().map { index, week in
                WeekBar(level: week.sets / top, sets: ProgressText.perWeek(week.sets), dateLabel: DateText.short(week.start),
                        isCurrent: index == weeks.count - 1, spoken: ProgressText.spokenWeek(week))
            },
            referenceLevel: reference / top
        )
    }

    // MARK: - Los ejercicios

    private func sections(_ sets: GroupSets) -> [Section] {
        // Una sola escala para las dos secciones: se comparan entre sí.
        let largest = max(Double(sets.exercises.first?.sets ?? 0), sets.indirect.first?.sets ?? 0)
        func row(_ id: ExerciseID, _ name: String, _ sets: Double, isIndirect: Bool) -> ExerciseRow {
            ExerciseRow(exerciseID: id, name: name, perWeek: ProgressText.perWeek(sets / Self.weeks), share: largest > 0 ? sets / largest : 0,
                        isIndirect: isIndirect, day: RoutineTint.of(exercise: id, from: nil, in: data.routines),
                        spoken: "\(name), \(ProgressText.setsPerWeek(sets / Self.weeks))")
        }
        let direct = sets.exercises.map { row($0.exerciseID, $0.name, Double($0.sets), isIndirect: false) }
        let indirect = sets.indirect.map { row($0.exerciseID, $0.name, $0.sets, isIndirect: true) }
        guard !indirect.isEmpty else { return [Section(title: ProgressText.exercisesTitle, perWeek: nil, exercises: direct)] }
        guard !direct.isEmpty else { return [Section(title: ProgressText.indirect, perWeek: nil, exercises: indirect)] }
        return [
            Section(title: ProgressText.direct, perWeek: ProgressText.perWeek(Double(sets.sets) / Self.weeks), exercises: direct),
            Section(title: ProgressText.indirect, perWeek: ProgressText.perWeek(sets.indirectSets / Self.weeks), exercises: indirect),
        ]
    }
}
