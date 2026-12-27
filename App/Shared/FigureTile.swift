import Presentation
import SwiftUI
import ViewModels

/// Una cifra destacada en su ficha: el número en grande y la etiqueta debajo. Dos seguidas van en un
/// `HStack` con `fixedSize(horizontal: false, vertical: true)`: así miden igual de alto.
struct FigureTile: View {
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
