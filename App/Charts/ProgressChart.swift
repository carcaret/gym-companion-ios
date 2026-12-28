import Charts
import Domain
import Presentation
import SwiftUI
import ViewModels

/// La gráfica de un ejercicio: una línea con toda su historia, sin desplazarla. Un toque enseña la sesión
/// del punto más cercano en un bocadillo, que se va solo a los 3 s o con otro toque en el mismo, y un
/// toque en otro punto lo cambia directamente, como «Últimas sesiones» (`TapSelection`). Arrastrando de lado
/// se recorren los puntos (`onChartTouch`).
struct ProgressChart: View {
    @Environment(\.look) private var look
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let chart: ExerciseChart
    let day: RoutineTint?
    /// Lo que dice VoiceOver: la gráfica es un solo elemento, y sus sesiones se leen en la lista.
    let label: String
    let selected: ExerciseModel.SelectedPoint?
    /// El dedo en la fecha de ese día; `nil` si no cae en ninguna.
    let touch: (ChartTouch<LocalDate>) -> Void

    /// Entre el borde y el primer punto, para que la fecha centrada debajo no se corte.
    private static let sideMargin: CGFloat = 24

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
            if let selected {
                RuleMark(x: x(selected.date))
                    .foregroundStyle(Color(look.secondaryText))
                    // Dentro de la gráfica: fuera de ella se cortaba. Con el aspecto del bocadillo de
                    // «Últimas sesiones».
                    .annotation(position: .top, spacing: 4, overflowResolution: .init(x: .fit(to: .chart), y: .fit(to: .chart))) {
                        bubble(selected)
                    }
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plot = geometry[anchor]
                    Rectangle().fill(.clear).contentShape(.rect)
                        .onChartTouch { location in
                            proxy.value(atX: location.x - plot.minX, as: Date.self).map { LocalDate($0) }
                        } perform: { touched($0) }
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
                    if let mark = mark(at: value.as(Date.self)) {
                        axisLabel(mark.label).fixedSize()
                    }
                }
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
        .accessibilityValue(selected.map { "\($0.summary), \($0.detail)" } ?? "")
        .accessibilityIdentifier(AccessibilityID.exerciseChart)
    }

    private var color: Color { Color(look.color(day)) }
    private var name: String { ExerciseText.measure(chart.measure) }

    private func x(_ date: LocalDate) -> PlottableValue<Date> { .value(ExerciseText.dateAxis, date.date) }
    private func y(_ point: ChartPoint) -> PlottableValue<Double> { .value(name, point.value) }

    /// El elegido y, sin ninguno, el último: cómo está ahora.
    private func isHighlighted(_ point: ChartPoint) -> Bool {
        point.date == selected?.date || (selected == nil && point.date == chart.points.last?.date)
    }

    private func mark(at date: Date?) -> DateAxis.Mark? {
        date.flatMap { date in chart.marks.first { $0.date == LocalDate(date) } }
    }

    private func axisLabel(_ text: String) -> some View {
        Text(text)
            .scaledNumber(12, .regular)
            .foregroundStyle(Color(look.secondaryText))
    }

    private func bubble(_ point: ExerciseModel.SelectedPoint) -> some View {
        VStack(spacing: 2) {
            Text(point.summary).scaledFont(12, .semibold).foregroundStyle(Color(look.text))
            Text(point.detail).scaledFont(11).foregroundStyle(Color(look.secondaryText))
        }
        .chartBubble()
    }

    /// Arrastrando, sin animar: el bocadillo va con el dedo.
    private func touched(_ touch: ChartTouch<LocalDate>) {
        guard case .tap = touch else { return self.touch(touch) }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { self.touch(touch) }
    }
}
