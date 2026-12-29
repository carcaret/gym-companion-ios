import Charts
import Domain
import Presentation
import SwiftUI
import ViewModels

/// La gráfica de un ejercicio: una línea con toda su historia, sin desplazarla. Tocarla, o arrastrar de lado
/// (`onChartTouch`), elige la sesión del punto más cercano, que se ve en la tarjeta (`SessionCard`); aquí, una
/// raya y su fecha resaltada, como la de las barras (decisión del usuario, 2026-12-29).
struct ProgressChart: View {
    @Environment(\.look) private var look
    let chart: ExerciseChart
    let day: RoutineTint?
    /// Lo que dice VoiceOver: la gráfica es un solo elemento, y sus sesiones se leen en la lista.
    let label: String
    let selected: ExerciseModel.ShownSession
    /// El dedo en la fecha de ese día; `nil` si no cae en ninguna.
    let touch: (LocalDate?) -> Void

    /// Entre el borde y el primer punto, para que la fecha centrada debajo no se corte.
    private static let sideMargin: CGFloat = 28

    var body: some View {
        Chart {
            ForEach(chart.points, id: \.date) { point in
                LineMark(x: x(point.date), y: y(point))
                    .interpolationMethod(.monotone)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                    .foregroundStyle(color)
                AreaMark(x: x(point.date), yStart: .value(name, chart.valueRange.lowerBound), yEnd: y(point))
                    .interpolationMethod(.monotone)  // la misma curva que la línea
                    .foregroundStyle(color.opacity(0.12))
                if chart.showsEveryPoint || isHighlighted(point) {
                    PointMark(x: x(point.date), y: y(point))
                        .foregroundStyle(color)
                        .symbolSize(isHighlighted(point) ? 90 : 30)
                }
            }
            RuleMark(x: x(selected.date))
                .foregroundStyle(Color(look.secondaryText))
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plot = geometry[anchor]
                    Rectangle().fill(.clear).contentShape(.rect)
                        .onChartTouch { location in
                            proxy.value(atX: location.x - plot.minX, as: Date.self).map { LocalDate($0) }
                        } perform: { touch($0) }
                }
            }
        }
        .chartYScale(domain: chart.valueRange)
        .chartXScale(domain: chart.dateRange.lowerBound.date...chart.dateRange.upperBound.date,
                     range: .plotDimension(padding: Self.sideMargin))
        .chartXAxis {
            AxisMarks(values: chart.marks.map(\.date.date)) { value in
                AxisGridLine().foregroundStyle(Color(look.line))
                // Cada fecha centrada en su línea.
                AxisValueLabel(anchor: .top) {
                    if let mark = mark(at: value.as(Date.self)), !chart.isCovered(mark, by: selected.date) {
                        axisLabel(mark.label).fixedSize()
                    }
                }
            }
            AxisMarks(values: [selected.date.date]) { _ in
                AxisValueLabel(anchor: .top) { MarkedDate(text: chart.markedDay(selected.date)) }
            }
        }
        // A la izquierda, como en la PWA.
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine().foregroundStyle(Color(look.line))
                AxisValueLabel {
                    // Entero también con letra grande: sin `fixedSize` salía «…».
                    if let number = value.as(Double.self) { axisLabel(LogText.decimal(number)).fixedSize() }
                }
            }
        }
        .frame(height: 200)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(selected.spoken)
        .accessibilityIdentifier(AccessibilityID.exerciseChart)
    }

    private var color: Color { Color(look.color(day)) }
    private var name: String { ExerciseText.measure(chart.measure) }

    private func x(_ date: LocalDate) -> PlottableValue<Date> { .value(ExerciseText.dateAxis, date.date) }
    private func y(_ point: ChartPoint) -> PlottableValue<Double> { .value(name, point.value) }

    private func isHighlighted(_ point: ChartPoint) -> Bool { point.date == selected.date }

    private func mark(at date: Date?) -> DateAxis.Mark? {
        date.flatMap { date in chart.marks.first { $0.date == LocalDate(date) } }
    }

    private func axisLabel(_ text: String) -> some View {
        Text(text)
            .scaledNumber(12, .regular)
            .foregroundStyle(Color(look.secondaryText))
    }
}
