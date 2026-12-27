import Domain

/// Los textos del resumen del mes.
public enum MonthSummaryText {
    public static let title = "Resumen del mes"

    public static func month(_ month: YearMonth) -> String { DateText.monthYear(month.firstDay) }

    public static func workouts(_ count: Int) -> String { Plural.workouts(count) }
}
