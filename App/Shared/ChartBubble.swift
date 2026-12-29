import Presentation
import SwiftUI
import ViewModels

/// Lo que dura el bocadillo de una gráfica.
enum ChartBubbleDuration {
    static let standard: Duration = .seconds(3)
}

extension EnvironmentValues {
    /// Lo que dura el bocadillo de una gráfica; las capturas lo alargan (`-bocadillos-largos`).
    @Entry var bubbleDuration: Duration = ChartBubbleDuration.standard
}

extension View {
    /// El aspecto del bocadillo que sale al tocar una barra o un punto de una gráfica.
    func chartBubble() -> some View {
        modifier(ChartBubble())
    }

    /// El bocadillo de `selection` se va solo a los 3 s (`bubbleDuration`), desde que se levanta el dedo. Cancelado por otro
    /// toque, no cierra nada: el bocadillo que se ve ya es otro (`try?` seguiría adelante y cerraría
    /// el nuevo).
    func expiringBubble<Value: Hashable & Sendable>(_ selection: Binding<TapSelection<Value>>) -> some View {
        modifier(ExpiringBubble(selection: selection))
    }
}

private struct ChartBubble: ViewModifier {
    @Environment(\.look) private var look

    func body(content: Content) -> some View {
        content
            .monospacedDigit()
            .fixedSize()
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(Color(look.surface2), in: .rect(cornerRadius: CGFloat(look.innerRadius)))
            .shadow(color: .black.opacity(0.45), radius: 9, y: 4)
    }
}

private struct ExpiringBubble<Value: Hashable & Sendable>: ViewModifier {
    @Binding var selection: TapSelection<Value>
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.bubbleDuration) private var duration

    func body(content: Content) -> some View {
        content.task(id: selection) {
            guard !selection.isHeld, let shown = selection.selected else { return }
            guard (try? await Task.sleep(for: duration)) != nil else { return }
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) { selection.expire(shown) }
        }
    }
}
