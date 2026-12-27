/// Un mes del calendario gregoriano, sin zona horaria: el del calendario del Historial y el del
/// resumen.
public struct YearMonth: Hashable, Comparable, Sendable {
    public let year: Int
    /// De 1 a 12.
    public let month: Int

    /// `nil` si el mes no existe.
    public init?(year: Int, month: Int) {
        guard (1...12).contains(month) else { return nil }
        self.year = year
        self.month = month
    }

    /// El mes de `date`.
    public init(of date: LocalDate) {
        year = date.year
        month = date.month
    }

    public var firstDay: LocalDate { LocalDate(year: year, month: month, day: 1)! }
    public var lastDay: LocalDate { adding(months: 1).firstDay.adding(days: -1) }
    public var dayCount: Int { lastDay.day }

    /// El mes de `months` meses después (antes, si es negativo).
    public func adding(months: Int) -> YearMonth {
        YearMonth(of: firstDay.adding(months: months))
    }

    public func contains(_ date: LocalDate) -> Bool {
        YearMonth(of: date) == self
    }

    public static func < (lhs: YearMonth, rhs: YearMonth) -> Bool {
        (lhs.year, lhs.month) < (rhs.year, rhs.month)
    }
}
