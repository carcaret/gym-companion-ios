import Application
import Domain
import Observation
import Presentation

/// El calendario del Historial (#136): el mes o el año entero, con cada día entrenado del color de su
/// rutina, y las dos cifras de encima. Se mueve entre el primer entreno y hoy.
@MainActor
@Observable
public final class TrainingCalendarModel {
    /// Lo que enseña el calendario.
    public enum Span: String, CaseIterable, Sendable {
        case month, year
    }

    /// Un día del calendario.
    public struct DayCell: Hashable, Sendable {
        public let date: LocalDate
        public let number: String
        public let isToday: Bool
        /// "14 de diciembre, Día 1", si se entrenó: solo esos se tocan y los lee VoiceOver.
        public let trainedLabel: String?
        /// El color de su rutina; una que ya no existe no tiene.
        public let tint: RoutineTint?
        public var isTrained: Bool { trainedLabel != nil }
    }

    /// Un mes del año, que se toca para pasar a él.
    public struct MonthCell: Hashable, Sendable, Identifiable {
        public var id: YearMonth { month }
        public let month: YearMonth
        /// "dic".
        public let title: String
        public let count: String
        /// "Diciembre, 10 entrenos".
        public let label: String
        /// Los de antes del primer entreno y los que aún no han llegado no se tocan.
        public let isAvailable: Bool
    }

    /// Una rutina de ahora y su color.
    public struct LegendItem: Hashable, Sendable, Identifiable {
        public let id: RoutineID
        public let name: String
        public let tint: RoutineTint?
    }

    /// Mes o año, si se ha elegido (`span`).
    private var chosenSpan: Span?
    /// El mes al que se ha pasado; `nil`, el de hoy.
    private var chosenMonth: YearMonth?

    private let app: AppModel
    private let clock: any Clock

    init(app: AppModel, clock: any Clock) {
        self.app = app
        self.clock = clock
    }

    private var data: TrainingData { app.current }

    // MARK: - Cifras

    public var weekStreak: Figure {
        let weeks = data.history.weekStreak(today: clock.today())
        return Figure(value: "\(weeks)", label: HistoryText.weekStreakLabel(weeks), phrase: HistoryText.weekStreak(weeks))
    }

    /// Los entrenos de este año, se mire el que se mire en el calendario.
    public var yearWorkouts: Figure {
        let year = clock.today().year
        let count = data.history.workoutCount(inYear: year)
        return Figure(value: "\(count)", label: HistoryText.workoutsLabel(count, inYear: year), phrase: HistoryText.workouts(count, inYear: year))
    }

    // MARK: - Mes o año

    public var span: Span {
        get { chosenSpan ?? .month }
        set { chosenSpan = newValue }
    }

    /// Lo elegido la última vez (`SceneStorage`), al abrir la app: no cambia lo que ya se haya elegido
    /// en esta.
    public func restoreSpan(_ rawValue: String?) {
        guard chosenSpan == nil, let span = rawValue.flatMap(Span.init(rawValue:)) else { return }
        chosenSpan = span
    }

    // MARK: - Lo que se mira

    private var availableMonths: ClosedRange<YearMonth> { data.history.calendarMonths(today: clock.today()) }

    /// El mes que se mira; en el año, uno de los suyos. Si al borrar ya no hay calendario tan atrás, el
    /// más cercano.
    private var shownMonth: YearMonth {
        let months = availableMonths
        return (chosenMonth ?? months.upperBound).clamped(to: months)
    }

    /// "Diciembre de 2026" o "2026".
    public var title: String {
        switch span {
        case .month: DateText.monthYear(shownMonth.firstDay)
        case .year: "\(shownMonth.year)"
        }
    }

    /// "10 entrenos": los del mes o el año que se mira.
    public var workouts: String {
        HistoryText.workouts(calendar.days.count { $0.routineID != nil })
    }

    private var calendar: TrainingCalendar {
        switch span {
        case .month: data.history.calendar(of: shownMonth)
        case .year: data.history.calendar(ofYear: shownMonth.year)
        }
    }

    /// Las semanas de lo que se mira, de lunes a domingo; `nil`, los huecos de fuera.
    public var weeks: [[DayCell?]] {
        let today = clock.today()
        let routines = data.routines
        let routineIDs = routines.map(\.id)
        return calendar.weeks.map { week in
            week.map { day in
                day.map { day in
                    DayCell(date: day.date, number: String(day.date.day), isToday: day.date == today,
                            trainedLabel: day.routineID.map { HistoryText.trainedDay(day.date, routine: RoutineText.shortName(routines.name(of: $0))) },
                            tint: day.routineID.flatMap { RoutineTint.of($0, in: routineIDs) })
                }
            }
        }
    }

    /// Los doce meses del año que se mira.
    public var yearMonths: [MonthCell] {
        let year = shownMonth.year
        let available = availableMonths
        let trained = data.history.calendar(ofYear: year).days.filter { $0.routineID != nil }
        let counts = Dictionary(grouping: trained, by: { YearMonth(of: $0.date) }).mapValues(\.count)
        return (1...12).compactMap { YearMonth(year: year, month: $0) }.map { month in
            let count = counts[month] ?? 0
            return MonthCell(month: month, title: DateText.shortMonth(month), count: "\(count)",
                             label: HistoryText.month(month, workouts: count), isAvailable: available.contains(month))
        }
    }

    /// Las rutinas de ahora: las que ya no existen salen en gris y no van aquí.
    public var legend: [LegendItem] {
        let routineIDs = data.routines.map(\.id)
        return data.routines.map { LegendItem(id: $0.id, name: RoutineText.shortName($0.name), tint: RoutineTint.of($0.id, in: routineIDs)) }
    }

    // MARK: - Pasar de mes o de año

    public var canShowPrevious: Bool { month(step: -1) != nil }
    public var canShowNext: Bool { month(step: 1) != nil }

    public func showPrevious() { move(step: -1) }
    public func showNext() { move(step: 1) }

    /// Tocar un mes en el año: se pasa a él.
    public func showMonth(_ month: YearMonth) {
        guard availableMonths.contains(month) else { return }
        chosenMonth = month
        span = .month
    }

    private func move(step: Int) {
        guard let month = month(step: step) else { return }
        chosenMonth = month
    }

    /// El mes que se miraría un paso (mes o año) más allá; `nil` si no hay nada.
    private func month(step: Int) -> YearMonth? {
        let months = availableMonths
        switch span {
        case .month:
            let month = shownMonth.adding(months: step)
            return months.contains(month) ? month : nil
        case .year:
            // El primero y el último pueden no tener ese mes: el más cercano de ese año.
            let month = shownMonth.adding(months: 12 * step).clamped(to: months)
            return month.year == shownMonth.year ? nil : month
        }
    }
}

private extension YearMonth {
    func clamped(to range: ClosedRange<YearMonth>) -> YearMonth {
        min(max(self, range.lowerBound), range.upperBound)
    }
}
