import Presentation
import SwiftUI
import ViewModels

/// Las cifras destacadas de una pantalla (el Historial, la ficha de un ejercicio, el resumen del mes), al
/// lado unas de otras; con letra grande no caben y van una debajo de otra.
struct FigureTiles: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let figures: [Figure]

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 9))
        layout {
            ForEach(figures, id: \.self) { FigureTile(figure: $0) }
        }
        // Todas igual de altas, aunque una etiqueta ocupe más líneas.
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Una cifra en su ficha: el número en grande y la etiqueta debajo.
private struct FigureTile: View {
    @Environment(\.look) private var look
    let figure: Figure

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(figure.value).scaledNumber(34).foregroundStyle(Color(look.text))
            Text(figure.label).scaledFont(13).foregroundStyle(Color(look.secondaryText))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .card(padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(figure.phrase)
    }
}
