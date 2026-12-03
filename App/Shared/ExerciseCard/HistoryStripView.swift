import Charts
import Presentation
import SwiftUI
import ViewModels

/// La tira "Últimas sesiones" de un ejercicio: seis columnas, la de hoy la última, en una gráfica
/// de barras de Swift Charts. Cada barra son las reps hechas, con una raya en el objetivo, sobre una
/// escala común recortada (`HistoryStrip.scale`); el peso va escrito encima donde cambia, con una
/// separación delante, y la cabecera dice lo que falta hoy (decisión del usuario, 2026-12-03). Un toque en una barra enseña su detalle (el tooltip de la PWA) en un
/// bocadillo encima, como las gráficas de Salud, y apaga las demás; se va solo a los pocos
/// segundos, con otro toque en la misma o donde no hay sesión, y un toque en otra barra lo cambia
/// directamente (`TapSelection`; decisiones del usuario, 2026-10-27 y 2026-10-28). Con la selección
/// por arrastre de Swift Charts, dentro de una lista que se desplaza había que mantener el dedo.
struct HistoryStripView: View {
    let strip: HistoryStripContent
    @State private var selection = TapSelection<Int>()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// El alto de las barras, en puntos (antes 30: 1 rep no se veía). Las vacías, las saltadas y las
    /// que quedan bajo el suelo de la escala tienen 3.
    private static let plotHeight: CGFloat = 44
    private static let minimumHeight = Double(3 / plotHeight)
    /// El hueco encima de las barras para el peso.
    private static let weightRowHeight: CGFloat = 16
    /// La raya del objetivo: 2 pt, en el color del texto para que se lea encima de la barra y fuera.
    private static let targetThickness: CGFloat = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(ProgressText.recentSessions).sectionLabelStyle()
                Spacer()
                if let status = strip.status {
                    Text(status.text)
                        .scaledFont(11, .medium)
                        .foregroundStyle(status == .met ? Theme.greenSoft : Theme.below)
                }
            }
            chart
        }
        .expiringBubble($selection)
        .accessibilityElement(children: .contain)
    }

    private var keys: [String] { strip.bars.indices.map(Self.key) }

    private var chart: some View {
        Chart {
            ForEach(Array(strip.bars.enumerated()), id: \.offset) { index, bar in
                // 2 pt a cada lado: los 4 pt entre columnas de la PWA.
                BarMark(x: .value("Sesión", Self.key(index)), yStart: .value("Altura", 0.0), yEnd: .value("Altura", height(bar)),
                        width: .inset(2))
                    .foregroundStyle(color(bar))
                    .opacity(opacity(index))
                    .cornerRadius(2)
                    .accessibilityLabel(bar.accessibilityText)
                    // En cada barra y no en la gráfica: en un contenedor pisaba lo de dentro.
                    .accessibilityIdentifier(AccessibilityID.stripBar(index))
                    .annotation(position: .top, spacing: 6, overflowResolution: .init(x: .fit(to: .chart), y: .disabled)) {
                        if selection.selected == index { bubble(bar) }
                    }
            }
        }
        .chartXScale(domain: keys)
        .chartYScale(domain: 0.0...1.0)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: keys) { value in
                AxisValueLabel {
                    if let key = value.as(String.self), let index = Int(key) {
                        Text(strip.bars[index].dateLabel).scaledFont(11).foregroundStyle(Theme.textSecondary)
                            .fixedSize()  // con letra grande, entera aunque roce la de al lado
                    }
                }
            }
        }
        .chartLegend(.hidden)
        .chartPlotStyle { $0.frame(height: Self.plotHeight) }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let plot = geometry[anchor]
                    currentOutline(proxy, plot)
                        .allowsHitTesting(false)
                    // Con un bocadillo abierto, las rayas, el peso y la separación se van: el overlay
                    // va encima de las anotaciones y lo taparían, y el bocadillo ya dice el peso y las
                    // reps. (Con la raya como `RectangleMark`, la captura 15 del 2026-12-03 salió sin
                    // bocadillo.)
                    if selection.selected == nil {
                        targets(proxy, plot)
                            .allowsHitTesting(false)
                        weights(proxy, plot)
                            .allowsHitTesting(false)
                    }
                    // Un toque normal: no compite con el desplazamiento de la lista.
                    Rectangle().fill(.clear).contentShape(.rect)
                        .onTapGesture { location in tap(proxy.value(atX: location.x - plot.minX, as: String.self)) }
                        .accessibilityHidden(true)
                }
            }
        }
        // El peso va por encima de las barras, fuera del área de la gráfica (el overlay no recorta).
        .padding(.top, Self.weightRowHeight)
    }

    /// La barra de hoy, con el borde claro de la PWA encima.
    @ViewBuilder
    private func currentOutline(_ proxy: ChartProxy, _ plot: CGRect) -> some View {
        if let index = strip.bars.firstIndex(where: \.isCurrent),
           let x = proxy.position(forX: Self.key(index)), let top = proxy.position(forY: height(strip.bars[index])) {
            UnevenRoundedRectangle(topLeadingRadius: 2, topTrailingRadius: 2)
                .stroke(Theme.text.opacity(0.6), lineWidth: 1)
                .frame(width: columnWidth(plot) - 4, height: plot.height - top)
                .position(x: plot.minX + x, y: plot.minY + (top + plot.height) / 2)
        }
    }

    /// La raya del objetivo de cada sesión, del ancho de su barra.
    private func targets(_ proxy: ChartProxy, _ plot: CGRect) -> some View {
        ForEach(Array(strip.bars.enumerated()), id: \.offset) { index, bar in
            if let session = bar.session, let x = proxy.position(forX: Self.key(index)), let y = proxy.position(forY: session.target) {
                Rectangle()
                    .fill(Theme.text)
                    .frame(width: columnWidth(plot) - 4, height: Self.targetThickness)
                    .position(x: plot.minX + x, y: plot.minY + y)
            }
        }
    }

    /// El peso encima de la primera sesión y de cada una donde cambia, y una línea fina entre la
    /// barra de antes y la del peso nuevo.
    private func weights(_ proxy: ChartProxy, _ plot: CGRect) -> some View {
        ForEach(Array(strip.bars.enumerated()), id: \.offset) { index, bar in
            if let session = bar.session, let label = session.weightLabel, let x = proxy.position(forX: Self.key(index)) {
                Text(label)
                    .scaledFont(11)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize()
                    .accessibilityHidden(true)  // ya lo dice cada barra
                    .position(x: plot.minX + x, y: plot.minY - Self.weightRowHeight / 2)
                if session.startsNewWeight {
                    Rectangle()
                        .fill(Theme.borderStrong)
                        .frame(width: 1, height: plot.height + Self.weightRowHeight)
                        .position(x: plot.minX + x - columnWidth(plot) / 2, y: plot.minY + (plot.height - Self.weightRowHeight) / 2)
                }
            }
        }
    }

    private func columnWidth(_ plot: CGRect) -> CGFloat { plot.width / CGFloat(strip.bars.count) }

    private func opacity(_ index: Int) -> Double {
        selection.selected == nil || selection.selected == index ? 1 : 0.4
    }

    /// Solo las sesiones tienen detalle: un toque en una vacía o saltada cuenta como fuera.
    private func tap(_ key: String?) {
        let session = key.flatMap(Int.init).flatMap { strip.bars[$0].isSelectable ? $0 : nil }
        withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { selection.tap(session) }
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

    private func height(_ bar: StripBar) -> Double {
        max(Self.minimumHeight, bar.session?.done ?? 0)
    }

    /// Un solo color para las sesiones, el azul de la app: lo que se compara es la altura contra la
    /// raya, no el tono.
    private func color(_ bar: StripBar) -> Color {
        switch bar.kind {
        case .empty: Theme.border.opacity(0.4)
        case .skipped: Theme.red.opacity(0.45)
        case .session: Theme.accent
        }
    }

}
