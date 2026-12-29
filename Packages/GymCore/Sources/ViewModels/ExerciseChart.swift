import Domain
import Presentation

/// La gráfica de la ficha de un ejercicio: los puntos de una medida y sus ejes.
public struct ExerciseChart: Hashable, Sendable {
    public let measure: ExerciseMeasure
    /// De la sesión más antigua a la más reciente.
    public let points: [ChartPoint]
    /// Los días de la primera sesión y de la última; con una sola, uno más a cada lado, y el punto queda
    /// en el medio.
    public let dateRange: ClosedRange<LocalDate>
    public let marks: [DateAxis.Mark]
    private let today: LocalDate

    public init(measure: ExerciseMeasure, points: [ChartPoint], today: LocalDate) {
        self.measure = measure
        self.points = points
        self.today = today
        let first = points.first?.date ?? today
        let last = points.last?.date ?? today
        dateRange = first == last ? first.adding(days: -1)...last.adding(days: 1) : first...last
        marks = DateAxis.marks(from: first, to: last, today: today)
    }

    /// El eje vertical, ajustado a los valores como en Chart.js (que no empieza en 0) con un
    /// margen de un 10 % arriba y abajo, sin bajar de 0. Swift Charts, con el relleno bajo la
    /// línea, incluiría el 0 y aplastaría la línea arriba.
    public var valueRange: ClosedRange<Double> {
        let values = points.map(\.value)
        guard let low = values.min(), let high = values.max() else { return 0...1 }
        let margin = high > low ? (high - low) / 10 : max(abs(high) / 10, 1)
        return max(0, low - margin)...(high + margin)
    }

    private static let maximumSymbols = 40

    /// Con muchas sesiones, los puntos se tocarían y taparían la línea.
    public var showsEveryPoint: Bool { points.count <= Self.maximumSymbols }

    /// La fecha resaltada debajo de la gráfica.
    public func markedDay(_ date: LocalDate) -> String { ExerciseText.markedDay(date, today: today) }

    /// Lo que ocupa la fecha resaltada a cada lado, como parte del ancho de la gráfica.
    private static let markedDayReach = 0.18

    /// La fecha resaltada pisaría la de esta marca del eje, que entonces no se escribe.
    public func isCovered(_ mark: DateAxis.Mark, by date: LocalDate) -> Bool {
        let span = dateRange.lowerBound.days(until: dateRange.upperBound)
        return Double(abs(mark.date.days(until: date))) < Double(span) * Self.markedDayReach
    }

    /// La sesión con punto más cercana a un día (donde cae el dedo).
    func date(nearestTo day: LocalDate) -> LocalDate? {
        points.min { abs($0.date.days(until: day)) < abs($1.date.days(until: day)) }?.date
    }
}
