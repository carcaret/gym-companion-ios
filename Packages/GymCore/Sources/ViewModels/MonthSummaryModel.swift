import Application
import Domain
import Observation
import Presentation

/// El resumen de un mes, en su pantalla (`AppRoute.month`) y en la tarjeta de Progreso.
@MainActor
@Observable
public final class MonthSummaryModel {
    /// Lo que enseña la pantalla de un mes: lo que no hay viene vacío y no sale.
    public struct Page: Hashable, Sendable {
        /// "Diciembre de 2026".
        public let title: String
        /// "13 entrenos, 2 más que en noviembre".
        public let workouts: String
        public let isEmpty: Bool
        /// Con cuánto color va cada grupo en el dibujo del cuerpo, según sus series por semana.
        public let bodyLevels: [MuscleGroup: Double]
        /// Lo que dice VoiceOver del dibujo; sin nada que pintar, nada.
        public let bodyDescription: String?
        public let increases: [IncreaseRow]
        /// "5 ejercicios".
        public let increasesCount: String
        /// Los récords de reps y las semanas seguidas.
        public let figures: [Figure]
    }

    /// Un ejercicio que ha subido de peso.
    public struct IncreaseRow: Hashable, Sendable, Identifiable {
        public var id: ExerciseID { exerciseID }
        public let exerciseID: ExerciseID
        public let name: String
        /// "57,5 → 60 kg".
        public let weights: String
        /// La fila entera, para VoiceOver.
        public let spoken: String

        public init(exerciseID: ExerciseID, name: String, weights: String, spoken: String) {
            self.exerciseID = exerciseID
            self.name = name
            self.weights = weights
            self.spoken = spoken
        }
    }

    /// El mes elegido; `nil`, el que toca enseñar hoy (la tarjeta).
    private var chosen: YearMonth?
    private let app: AppModel
    private let clock: any Clock

    public init(month: YearMonth? = nil, app: AppModel, clock: any Clock) {
        chosen = month
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }

    public var month: YearMonth { chosen ?? data.summaryMonth(on: clock.today()) }

    private var summary: MonthSummary { data.monthSummary(month, today: clock.today()) }

    // MARK: - Pasar de mes

    /// Los mismos meses que el calendario del Historial.
    private var months: ClosedRange<YearMonth> { data.history.calendarMonths(today: clock.today()) }

    public var canShowPrevious: Bool { month > months.lowerBound }
    public var canShowNext: Bool { month < months.upperBound }

    public func showPrevious() {
        if canShowPrevious { chosen = month.adding(months: -1) }
    }

    public func showNext() {
        if canShowNext { chosen = month.adding(months: 1) }
    }

    // MARK: - La pantalla

    /// De una vez: el resumen recorre todo el historial.
    public var page: Page {
        let summary = summary
        return Page(
            title: MonthSummaryText.month(summary.month), workouts: MonthSummaryText.workouts(summary), isEmpty: summary.workouts == 0,
            bodyLevels: BodyMap.levels(of: summary.groupSets, weeks: summary.weeks),
            bodyDescription: ProgressText.bodySummary(summary.groupSets, weeks: summary.weeks),
            increases: summary.weightIncreases.map(row), increasesCount: MonthSummaryText.increasesCount(summary.weightIncreases.count),
            figures: figures(summary)
        )
    }

    private func row(_ increase: WeightIncrease) -> IncreaseRow {
        let name = data.catalog.name(of: increase.exerciseID)
        return IncreaseRow(exerciseID: increase.exerciseID, name: name, weights: MonthSummaryText.increase(increase),
                           spoken: MonthSummaryText.spokenIncrease(increase, name: name))
    }

    private func figures(_ summary: MonthSummary) -> [Figure] {
        var figures: [Figure] = []
        let records = summary.repRecords.count
        if records > 0 {
            figures.append(Figure(value: "\(records)", label: MonthSummaryText.repRecordsLabel(records), phrase: MonthSummaryText.repRecords(records)))
        }
        let weeks = summary.weekStreak
        if weeks > 0 {
            figures.append(Figure(value: "\(weeks)", label: MonthSummaryText.weekStreakLabel(weeks, inProgress: summary.isInProgress),
                                  phrase: MonthSummaryText.weekStreak(weeks, inProgress: summary.isInProgress)))
        }
        return figures
    }

    // MARK: - La tarjeta de Progreso

    /// "Tu diciembre".
    public var cardTitle: String { MonthSummaryText.card(month) }

    /// "5 subidas de peso y 3 récords de reps" o, si no hay nada que destacar, sus entrenos.
    public var cardDetail: String {
        let summary = summary
        return MonthSummaryText.highlights(increases: summary.weightIncreases.count, repRecords: summary.repRecords.count)
            ?? MonthSummaryText.workouts(summary.workouts)
    }
}
