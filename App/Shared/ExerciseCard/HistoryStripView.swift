import Presentation
import SwiftUI
import ViewModels

/// La tira "Últimas sesiones" de la tarjeta de un ejercicio: seis columnas (`StripChart`), la de hoy la
/// última, y en la cabecera lo que falta hoy (decisión del usuario, 2026-12-03). Un toque en una barra
/// enseña su detalle (el tooltip de la PWA) en un bocadillo encima, como las gráficas de Salud, y resalta
/// su fecha; se va solo a los pocos segundos, con otro toque en la misma o donde no hay sesión, y un
/// toque en otra barra lo cambia directamente (`TapSelection`; decisiones del usuario, 2026-10-27 y
/// 2026-10-28). Arrastrando de lado se recorren (`onChartTouch`).
struct HistoryStripView: View {
    @Environment(\.look) private var look
    let strip: HistoryStripContent
    let day: RoutineTint?
    @State private var selection = TapSelection<Int>()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Antes 44: con el punto del objetivo, 1 rep apenas se separaba.
    private static let height: CGFloat = 64

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(ExerciseText.recentSessions).sectionLabelStyle()
                Spacer()
                if let status = strip.status {
                    Text(status.text)
                        .scaledFont(11, .medium)
                        .foregroundStyle(status == .met ? Color(look.success) : Color(look.belowTarget))
                }
            }
            StripChart(bars: strip.bars, day: day, height: Self.height, selection: .bubble, selected: selection.selected) { touch in
                switch touch {
                case .tap(let index): withAnimation(reduceMotion ? nil : .easeOut(duration: 0.15)) { selection.tap(index) }
                case .drag(let index): selection.drag(to: index)
                case .end: selection.endDrag()
                }
            }
        }
        .expiringBubble($selection)
        .accessibilityElement(children: .contain)
    }
}
