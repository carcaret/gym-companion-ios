/// Un día del calendario y la rutina del entreno que se terminó en él, si lo hubo (también si esa
/// rutina ya no existe).
public struct CalendarDay: Hashable, Sendable {
    public let date: LocalDate
    public let routineID: RoutineID?

    public init(date: LocalDate, routineID: RoutineID? = nil) {
        self.date = date
        self.routineID = routineID
    }
}

/// Los días de un mes o de un año, colocados por semanas de lunes a domingo.
public struct TrainingCalendar: Hashable, Sendable {
    /// Cada semana, sus siete días; `nil` los que caen fuera del mes o del año. Un mes ocupa de 4 a 6
    /// semanas y un año, 53 (54 si es bisiesto y empieza en domingo).
    public let weeks: [[CalendarDay?]]

    /// Los días, sin los huecos.
    public var days: [CalendarDay] { weeks.joined().compactMap(\.self) }

    init(from firstDay: LocalDate, to lastDay: LocalDate, routines: [LocalDate: RoutineID]) {
        let weekCount = firstDay.weekStart.days(until: lastDay) / 7 + 1
        weeks = (0..<weekCount).map { week in
            (0..<7).map { weekday in
                let date = firstDay.weekStart.adding(days: week * 7 + weekday)
                return (firstDay...lastDay).contains(date) ? CalendarDay(date: date, routineID: routines[date]) : nil
            }
        }
    }
}

extension Collection where Element == Session {
    /// El calendario de un mes.
    public func calendar(of month: YearMonth) -> TrainingCalendar {
        TrainingCalendar(from: month.firstDay, to: month.lastDay, routines: routinesByDay)
    }

    /// El calendario de un año entero.
    public func calendar(ofYear year: Int) -> TrainingCalendar {
        TrainingCalendar(from: LocalDate(year: year, month: 1, day: 1)!, to: LocalDate(year: year, month: 12, day: 31)!, routines: routinesByDay)
    }

    /// Los meses que se pueden mirar: desde el del primer entreno terminado hasta el de `today`.
    public func calendarMonths(today: LocalDate) -> ClosedRange<YearMonth> {
        let current = YearMonth(of: today)
        let first = lazy.filter(\.completed).map(\.date).min().map(YearMonth.init(of:)) ?? current
        return Swift.min(first, current)...current
    }

    /// Cuántos entrenos se terminaron en ese año natural.
    public func workoutCount(inYear year: Int) -> Int {
        count { $0.completed && $0.date.year == year }
    }

    /// Semanas seguidas, de lunes a domingo, con algún entreno terminado, contando hacia atrás desde
    /// la de `today`. La semana en curso suma si ya tiene uno; si no, no rompe la racha.
    public func weekStreak(today: LocalDate) -> Int {
        let trained = Set(filter { $0.completed && $0.date <= today }.map(\.date.weekStart))
        let current = today.weekStart
        var week = trained.contains(current) ? current : current.adding(days: -7)
        var streak = 0
        while trained.contains(week) {
            streak += 1
            week = week.adding(days: -7)
        }
        return streak
    }

    private var routinesByDay: [LocalDate: RoutineID] {
        Dictionary(filter(\.completed).map { ($0.date, $0.routineID) }, uniquingKeysWith: { _, last in last })
    }
}
