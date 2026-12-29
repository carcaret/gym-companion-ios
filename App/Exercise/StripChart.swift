import Charts
import Presentation
import SwiftUI

/// Las barras de las últimas sesiones de un ejercicio, en «Últimas» de su ficha. Cada una son las reps
/// hechas, sobre una escala común recortada (`HistoryStrip.scale`), del color del día y más apagada cuanto
/// más atrás queda su peso, que va escrito encima donde cambia, con una separación delante. Con el peso de
/// ahora, un punto se apoya en el objetivo: el hueco hasta la barra son las reps que faltaron (decisión del usuario, 2026-12-28). La que se mira se
/// marca en la fecha, y las demás no se apagan: lo apagado ya quiere decir otro peso (2026-12-29).
struct StripChart: View {
    @Environment(\.look) private var look
    let bars: [StripBar]
    let day: RoutineTint?
    /// El alto de las barras, en puntos.
    let height: CGFloat
    let selected: Int?
    /// El dedo en la sesión de esa columna; `nil`, en un hueco o fuera.
    let touch: (ChartTouch<Int>) -> Void

    /// Los huecos y las que quedan bajo el suelo de la escala.
    private static let minimumBarHeight: CGFloat = 3
    /// Encima de las barras: el peso y, debajo, el sitio del punto del objetivo más alto.
    private static let weightRowHeight: CGFloat = 26
    private static let weightCenter: CGFloat = 18
    private static let dotDiameter: CGFloat = 7

    var body: some View {
        Chart {
            ForEach(Array(bars.enumerated()), id: \.offset) { index, bar in
                // 2 pt a cada lado: los 4 pt entre columnas de la PWA.
                BarMark(x: .value("Sesión", Self.key(index)), yStart: .value("Altura", 0.0), yEnd: .value("Altura", level(bar)),
                        width: .inset(2))
                    .foregroundStyle(color(bar))
                    .opacity(bar.session?.opacity ?? 1)
                    .cornerRadius(CGFloat(look.tagRadius))
                    .accessibilityLabel(bar.accessibilityText)
                    // En cada barra y no en la gráfica: en un contenedor pisaba lo de dentro.
                    .accessibilityIdentifier(AccessibilityID.stripBar(index))
                if let target = bar.session?.target { targetDot(target, index) }
            }
        }
        .chartXScale(domain: keys)
        .chartYScale(domain: 0.0...1.0)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: keys) { value in
                AxisValueLabel {
                    if let key = value.as(String.self), let index = Int(key) { dateLabel(index) }
                }
            }
        }
        .chartLegend(.hidden)
        .chartPlotStyle { $0.frame(height: height) }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plot = geometry[anchor]
                    weights(proxy, plot)
                        .allowsHitTesting(false)
                    Rectangle().fill(.clear).contentShape(.rect)
                        .onChartTouch(value: { session(at: proxy.value(atX: $0.x - plot.minX, as: String.self)) }, perform: touch)
                        .accessibilityHidden(true)
                }
            }
        }
        // El peso va por encima de las barras, fuera del área de la gráfica (el overlay no recorta).
        .padding(.top, Self.weightRowHeight)
    }

    /// Apoyado en el objetivo, a 1 pt para que no se funda con la barra.
    private func targetDot(_ target: StripTarget, _ index: Int) -> some ChartContent {
        PointMark(x: .value("Sesión", Self.key(index)), y: .value("Altura", target.level))
            .symbol {
                Circle()
                    .fill(Color(target.isMissed ? look.belowTarget : look.color(day)))
                    .frame(width: Self.dotDiameter, height: Self.dotDiameter)
            }
            .offset(y: -(Self.dotDiameter / 2 + 1))
            .accessibilityHidden(true)  // ya lo dice cada barra
    }

    private var keys: [String] { bars.indices.map(Self.key) }

    private func dateLabel(_ index: Int) -> some View {
        let isMarked = selected == index
        return Text(bars[index].dateLabel)
            .scaledFont(11, isMarked ? .semibold : .regular)
            .foregroundStyle(Color(isMarked ? look.background : look.secondaryText))
            .fixedSize()  // con letra grande, entera aunque roce la de al lado
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(isMarked ? Color(look.text) : .clear, in: .capsule)
    }

    /// El peso encima de la primera sesión y de cada una donde cambia, y una línea fina entre la
    /// barra de antes y la del peso nuevo.
    private func weights(_ proxy: ChartProxy, _ plot: CGRect) -> some View {
        ForEach(Array(bars.enumerated()), id: \.offset) { index, bar in
            if let session = bar.session, let label = session.weightLabel, let x = proxy.position(forX: Self.key(index)) {
                Text(label)
                    .scaledFont(11)
                    .foregroundStyle(Color(look.secondaryText))
                    .fixedSize()
                    .accessibilityHidden(true)  // ya lo dice cada barra
                    .position(x: plot.minX + x, y: plot.minY - Self.weightCenter)
                if session.startsNewWeight {
                    Rectangle()
                        .fill(Color(look.strongLine))
                        .frame(width: 1, height: plot.height + Self.weightRowHeight)
                        .position(x: plot.minX + x - plot.width / CGFloat(bars.count) / 2, y: plot.minY + (plot.height - Self.weightRowHeight) / 2)
                }
            }
        }
    }

    private func session(at key: String?) -> Int? {
        key.flatMap(Int.init).flatMap { bars[$0].session == nil ? nil : $0 }
    }

    private static func key(_ index: Int) -> String { "\(index)" }

    private func level(_ bar: StripBar) -> Double {
        max(Double(Self.minimumBarHeight / height), bar.session?.done ?? 0)
    }

    /// Un solo color para las sesiones, el del día: lo que se compara es la altura.
    private func color(_ bar: StripBar) -> Color {
        bar.session == nil ? Color(look.line).opacity(0.4) : Color(look.color(day))
    }
}
