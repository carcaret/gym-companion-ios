import Domain

/// Las marcas del eje de las fechas de una gráfica que enseña toda la historia sin desplazarla: meses o
/// años según lo larga que sea, las justas para que no se pisen.
public enum DateAxis {
    public struct Mark: Hashable, Sendable {
        public let date: LocalDate
        public let label: String

        public init(date: LocalDate, label: String) {
            self.date = date
            self.label = label
        }
    }

    private static let maximumMarks = 5
    /// Cada cuántos meses va una marca: cada mes, cada dos… cada año, cada cinco.
    private static let steps = [1, 2, 3, 6, 12, 24, 60, 120]

    /// En el día 1 de los meses, con las etiquetas «oct», «nov» y, en enero, el año. Si no cabe ningún
    /// enero y no es de este año, el primero lo dice («abr 2024»). Con menos de dos meses que marcar, el
    /// primer día y el último.
    public static func marks(from first: LocalDate, to last: LocalDate, today: LocalDate) -> [Mark] {
        let starts = monthStarts(from: first, to: last)
        guard starts.count > 1 else {
            return (first == last ? [first] : [first, last]).map { Mark(date: $0, label: DateText.dayMonth($0)) }
        }
        let months = steps.lazy.map { step in starts.filter { index(of: $0) % step == 0 } }.first { $0.count <= maximumMarks } ?? []
        let saysYear = months.contains { $0.month == 1 } || months.first?.year == today.year
        return months.enumerated().map { position, month in
            Mark(date: month.firstDay, label: label(of: month, withYear: position == 0 && !saysYear))
        }
    }

    private static func monthStarts(from first: LocalDate, to last: LocalDate) -> [YearMonth] {
        var month = YearMonth(of: first)
        if month.firstDay < first { month = month.adding(months: 1) }
        var starts: [YearMonth] = []
        while month.firstDay <= last {
            starts.append(month)
            month = month.adding(months: 1)
        }
        return starts
    }

    /// Los meses desde el año 0: así las marcas caen siempre en los mismos (enero, abril, julio, octubre).
    private static func index(of month: YearMonth) -> Int { month.year * 12 + month.month - 1 }

    private static func label(of month: YearMonth, withYear: Bool) -> String {
        if month.month == 1 { return String(month.year) }
        return withYear ? "\(DateText.shortMonth(month)) \(month.year)" : DateText.shortMonth(month)
    }
}
