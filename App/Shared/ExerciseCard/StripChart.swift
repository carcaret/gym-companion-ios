import Charts
import Presentation
import SwiftUI

/// Las barras de las últimas sesiones de un ejercicio: la tira de la tarjeta (`HistoryStripView`) y
/// «Últimas» en su ficha. Cada una son las reps hechas, sobre una escala común recortada
/// (`HistoryStrip.scale`), del color del día y más apagada cuanto más atrás queda su peso, que va escrito
/// encima donde cambia, con una separación delante. Con el peso de ahora, un punto se apoya en el objetivo:
/// el hueco hasta la barra son las reps que faltaron (decisión del usuario, 2026-12-28).
struct StripChart: View {
    /// Cómo se ve la sesión elegida.
    enum Selection {
        /// Un bocadillo encima, con las demás apagadas.
        case bubble
        /// La fecha resaltada: el detalle está fuera de la gráfica.
        case date
    }

    @Environment(\.look) private var look
    let bars: [StripBar]
    let day: RoutineTint?
    /// El alto de las barras, en puntos.
    let height: CGFloat
    let selection: Selection
    let selected: Int?
    /// Un toque en la sesión de esa columna; `nil`, en una vacía o saltada, o fuera.
    let tap: (Int?) -> Void

    /// Las vacías, las saltadas y las que quedan bajo el suelo de la escala.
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
                    .opacity(opacity(index) * (bar.session?.opacity ?? 1))
                    .cornerRadius(CGFloat(look.tagRadius))
                    .accessibilityLabel(bar.accessibilityText)
                    // En cada barra y no en la gráfica: en un contenedor pisaba lo de dentro.
                    .accessibilityIdentifier(AccessibilityID.stripBar(index))
                    .annotation(position: .top, spacing: 6, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        if showsBubble, selected == index { bubble(bar) }
                    }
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
                    // Con un bocadillo abierto, el peso y la separación se van: el overlay va encima de
                    // las anotaciones y lo taparían, y el bocadillo ya dice el peso.
                    if !(showsBubble && selected != nil) {
                        weights(proxy, plot)
                            .allowsHitTesting(false)
                    }
                    // Un toque normal: no compite con el desplazamiento de la pantalla.
                    Rectangle().fill(.clear).contentShape(.rect)
                        .onTapGesture { location in tapped(proxy.value(atX: location.x - plot.minX, as: String.self)) }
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
            .opacity(opacity(index))
            .accessibilityHidden(true)  // ya lo dice cada barra
    }

    private var keys: [String] { bars.indices.map(Self.key) }
    private var showsBubble: Bool { selection == .bubble }

    private func dateLabel(_ index: Int) -> some View {
        let isMarked = !showsBubble && selected == index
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
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize()
                    .accessibilityHidden(true)  // ya lo dice cada barra
                    .position(x: plot.minX + x, y: plot.minY - Self.weightCenter)
                if session.startsNewWeight {
                    Rectangle()
                        .fill(Theme.borderStrong)
                        .frame(width: 1, height: plot.height + Self.weightRowHeight)
                        .position(x: plot.minX + x - plot.width / CGFloat(bars.count) / 2, y: plot.minY + (plot.height - Self.weightRowHeight) / 2)
                }
            }
        }
    }

    private func opacity(_ index: Int) -> Double {
        !showsBubble || selected == nil || selected == index ? 1 : 0.4
    }

    /// Solo las sesiones tienen detalle: un toque en una vacía o saltada cuenta como fuera.
    private func tapped(_ key: String?) {
        tap(key.flatMap(Int.init).flatMap { bars[$0].isSelectable ? $0 : nil })
    }

    /// El detalle de una sesión: el peso y las reps destacados, y debajo el e1RM (las dos líneas del
    /// tooltip de la PWA, al revés), centradas. Sin la fecha: ya está debajo de la barra (decisión
    /// del usuario, 2026-10-27).
    @ViewBuilder
    private func bubble(_ bar: StripBar) -> some View {
        if let bubble = bar.bubble {
            VStack(alignment: .center, spacing: 2) {
                Text(bubble.main).scaledFont(12, .semibold).foregroundStyle(Theme.text)
                if let secondary = bubble.secondary {
                    Text(secondary).scaledFont(11).foregroundStyle(Theme.textSecondary)
                }
            }
            .chartBubble()
            .transition(.opacity.combined(with: .scale(scale: 0.9, anchor: .bottom)))
        }
    }

    private static func key(_ index: Int) -> String { "\(index)" }

    private func level(_ bar: StripBar) -> Double {
        max(Double(Self.minimumBarHeight / height), bar.session?.done ?? 0)
    }

    /// Un solo color para las sesiones, el del día: lo que se compara es la altura.
    private func color(_ bar: StripBar) -> Color {
        switch bar.kind {
        case .empty: Theme.border.opacity(0.4)
        case .skipped: Theme.red.opacity(0.45)
        case .session: Color(look.color(day))
        }
    }
}
