import Application
import Domain
import Observation
import Presentation

/// La ficha de un ejercicio, que se abre desde Entrenar, Progreso y Todos los ejercicios
/// (`AppRoute.exercise`): las barras de las últimas sesiones o la gráfica de toda su historia en una
/// medida (`ExerciseTab`), con la sesión que se mira encima (`ExerciseModel+Shown.swift`), y sus últimas
/// sesiones. Cuentan los entrenos terminados, sin los que se saltó.
@MainActor
@Observable
public final class ExerciseModel {
    /// Una sesión: "21 dic" y "60 kg · 10·10·8".
    public struct SessionRow: Hashable, Sendable, Identifiable {
        public var id: LocalDate { date }
        public let date: LocalDate
        public let day: String
        public let summary: String
        public let isRecord: Bool
        /// Entera, para VoiceOver.
        public let spoken: String
    }

    private static let sessionsShown = 10

    public let exercise: ExerciseID
    /// La rutina desde la que se abre, si se abre desde una.
    private let routine: RoutineID?
    private var chosenTab = ExerciseTab.recent
    /// El día de la sesión desde la que se abre, si se abre desde una.
    let openedDay: LocalDate?
    /// La sesión que se mira: la de `openedDay` o la que se ha tocado; `nil`, la del plan. Es de la ficha y
    /// no de la pestaña: cambiar de una a otra la conserva.
    var chosenSession: LocalDate?
    private let app: AppModel
    let clock: any Clock

    public init(exercise: ExerciseID, from routine: RoutineID?, on day: LocalDate? = nil, app: AppModel, clock: any Clock) {
        self.exercise = exercise
        self.routine = routine
        openedDay = day
        chosenSession = day
        self.app = app
        self.clock = clock
    }

    var data: TrainingData { app.current }

    public var name: String { data.catalog.name(of: exercise) }
    public var group: MuscleGroup? { data.catalog[exercise]?.group }
    public var groupName: String { GroupText.name(group) }
    /// El color de la pantalla: el del día desde el que se abre; sin rutina, neutro.
    public var day: RoutineTint? { RoutineTint.of(exercise: exercise, from: routine, in: data.routines) }

    // MARK: - Lo que se ve

    /// «Últimas», si alguna vez se han apuntado reps, y las medidas que se ofrecen.
    public var tabs: [ExerciseTab] {
        (recentSessions.isEmpty ? [] : [.recent]) + ExerciseMeasure.offered(in: data.history.evolution(of: exercise)).map(ExerciseTab.measure)
    }

    /// La elegida o, si no tiene nada, la primera que lo tenga.
    public var tab: ExerciseTab? {
        let tabs = tabs
        return tabs.contains(chosenTab) ? chosenTab : tabs.first
    }

    public func choose(_ tab: ExerciseTab) {
        chosenTab = tab
    }

    // MARK: - La gráfica

    /// La de la medida elegida; `nil` en «Últimas» y si no hay nada que pintar.
    public var chart: ExerciseChart? {
        guard case .measure(let measure) = tab, let points = data.history.evolution(of: exercise)[measure] else { return nil }
        return ExerciseChart(measure: measure, points: points, today: clock.today())
    }

    /// La gráfica en una frase, para VoiceOver.
    public var chartLabel: String? {
        guard let chart, let first = chart.points.first, let last = chart.points.last else { return nil }
        guard first != last else { return ExerciseText.chart(chart.measure, only: last.value, on: dayText(last.date)) }
        return ExerciseText.chart(chart.measure, from: first.value, on: dayText(first.date), to: last.value, on: dayText(last.date))
    }

    // MARK: - Las sesiones

    /// Las últimas, la más reciente primero.
    public var sessions: [SessionRow] {
        let records = records
        return data.history.lastSessions(for: exercise, limit: Self.sessionsShown).map { row($0, record: records[$0.date]) }
    }

    /// Cómo estaba hace 3 meses, si hay una sesión de entonces: cuando el avance se ralentiza, en unas
    /// semanas parece parado (decisión del usuario, 2026-11-27). Con las gráficas de toda la historia y no
    /// en «Últimas», que habla de ahora (2026-12-28).
    public var lookBack: SessionRow? {
        guard tab != .recent else { return nil }
        return data.progress(of: exercise, anchor: clock.today()).lookBack.map { row($0, record: records[$0.date]) }
    }

    /// Nunca se ha hecho: la pantalla dice qué saldrá aquí.
    public var isEmpty: Bool { sessions.isEmpty }

    private var records: [LocalDate: RecordKind] {
        let own = data.history.exerciseRecords().filter { $0.exerciseID == exercise }
        return Dictionary(own.map { ($0.date, $0.kind) }, uniquingKeysWith: { first, _ in first })
    }

    private func row(_ session: ExerciseSession, record: RecordKind?) -> SessionRow {
        let day = dayText(session.date)
        return SessionRow(date: session.date, day: day, summary: LogText.summary(session.log), isRecord: record != nil,
                          spoken: ExerciseText.spokenSession(session.log, day: day, record: record))
    }

    func dayText(_ date: LocalDate) -> String { ExerciseText.day(date, today: clock.today()) }
}
