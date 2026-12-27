import Application
import Domain
import Observation
import Presentation

/// La ficha de un ejercicio, que se abre desde Entrenar, Progreso y Todos los ejercicios
/// (`AppRoute.exercise`): la gráfica de toda su historia en la medida elegida, su mejor marca y sus
/// últimas sesiones. Cuentan los entrenos terminados, sin los que se saltó.
@MainActor
@Observable
public final class ExerciseModel {
    /// Una cifra de la mejor marca: el número en grande y qué es.
    public struct Figure: Hashable, Sendable {
        public let value: String
        public let label: String

        public init(value: String, label: String) {
            self.value = value
            self.label = label
        }
    }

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

    /// El punto elegido en la gráfica: lo que se hizo ese día y, debajo, el día y el valor.
    public struct SelectedPoint: Hashable, Sendable {
        public let date: LocalDate
        public let summary: String
        public let detail: String

        public init(date: LocalDate, summary: String, detail: String) {
            self.date = date
            self.summary = summary
            self.detail = detail
        }
    }

    private static let sessionsShown = 10

    public let exercise: ExerciseID
    /// La rutina desde la que se abre, si se abre desde una.
    private let routine: RoutineID?
    private var chosenMeasure = ExerciseMeasure.weight
    /// La sesión del punto elegido. Es de la ficha y no de la gráfica: cambiar de medida la conserva.
    public var selection = TapSelection<LocalDate>()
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

    // MARK: - La gráfica

    /// Las que se pueden elegir: las que tienen algún punto (sin peso, solo las reps).
    public var measures: [ExerciseMeasure] { available(in: data.history.evolution(of: exercise)) }

    /// La elegida o, si no tiene puntos, la primera que los tenga.
    public var measure: ExerciseMeasure? { shown(in: data.history.evolution(of: exercise)) }

    public func choose(_ measure: ExerciseMeasure) {
        chosenMeasure = measure
    }

    /// `nil` si no hay nada que pintar.
    public var chart: ExerciseChart? {
        let evolution = data.history.evolution(of: exercise)
        guard let measure = shown(in: evolution), let points = evolution[measure] else { return nil }
        return ExerciseChart(measure: measure, points: points, today: clock.today())
    }

    /// La gráfica en una frase, para VoiceOver.
    public var chartLabel: String? {
        guard let chart, let first = chart.points.first, let last = chart.points.last else { return nil }
        guard first != last else { return ExerciseText.chart(chart.measure, only: last.value, on: dayText(last.date)) }
        return ExerciseText.chart(chart.measure, from: first.value, on: dayText(first.date), to: last.value, on: dayText(last.date))
    }

    /// Un toque en la gráfica, en la fecha de `day` (`nil`, fuera): elige la sesión más cercana; en la que
    /// ya se ve, la quita.
    public func tap(near day: LocalDate?) {
        selection.tap(day.flatMap { chart?.date(nearestTo: $0) })
    }

    /// Lo que dice el bocadillo; nada si la medida no tiene punto en la sesión elegida.
    public var selectedPoint: SelectedPoint? {
        guard let date = selection.selected, let chart, let point = chart.points.first(where: { $0.date == date }),
              let log = data.history.session(on: date)?.log(of: exercise) else { return nil }
        return SelectedPoint(date: date, summary: LogText.summary(log),
                             detail: ExerciseText.bubbleDetail(chart.measure, value: point.value, day: dayText(date)))
    }

    private func available(in evolution: [ExerciseMeasure: [ChartPoint]]) -> [ExerciseMeasure] {
        ExerciseMeasure.allCases.filter { evolution[$0] != nil }
    }

    private func shown(in evolution: [ExerciseMeasure: [ChartPoint]]) -> ExerciseMeasure? {
        let available = available(in: evolution)
        return available.contains(chosenMeasure) ? chosenMeasure : available.first
    }

    // MARK: - La mejor marca y las sesiones

    /// El peso más alto y las mejores reps con ese peso; sin peso, solo las reps.
    public var figures: [Figure] {
        guard let best = data.history.personalBest(of: exercise) else { return [] }
        let reps = Figure(value: String(best.totalReps), label: ExerciseText.bestRepsLabel(best.session.log))
        return best.weight > 0 ? [Figure(value: LogText.weight(best.weight), label: ExerciseText.bestWeightLabel), reps] : [reps]
    }

    /// Las últimas, la más reciente primero.
    public var sessions: [SessionRow] {
        let records = records
        return data.history.lastSessions(for: exercise, limit: Self.sessionsShown).map { row($0, record: records[$0.date]) }
    }

    /// Cómo estaba hace 3 meses, si hay una sesión de entonces: cuando el avance se ralentiza, en unas
    /// semanas parece parado (decisión del usuario, 2026-11-27).
    public var lookBack: SessionRow? {
        data.progress(of: exercise, anchor: clock.today()).lookBack.map { row($0, record: records[$0.date]) }
    }

    /// Nunca se ha hecho: la pantalla dice qué saldrá aquí.
    public var isEmpty: Bool { sessions.isEmpty }

    /// Una de sus sesiones, en el Historial.
    public func openSession(_ date: LocalDate) {
        showSession(date)
    }

    private var records: [LocalDate: RecordKind] {
        let own = data.history.exerciseRecords().filter { $0.exerciseID == exercise }
        return Dictionary(own.map { ($0.date, $0.kind) }, uniquingKeysWith: { first, _ in first })
    }

    private func row(_ session: ExerciseSession, record: RecordKind?) -> SessionRow {
        let day = dayText(session.date)
        return SessionRow(date: session.date, day: day, summary: LogText.summary(session.log), isRecord: record != nil,
                          spoken: ExerciseText.spokenSession(session.log, day: day, record: record))
    }

    private func dayText(_ date: LocalDate) -> String { ExerciseText.day(date, today: clock.today()) }
}
