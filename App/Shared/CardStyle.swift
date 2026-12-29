import Presentation
import SwiftUI

// Las tarjetas, las filas y el fondo de las pantallas del iPhone, con los colores y los radios del
// aspecto (`Look`).

extension View {
    /// Una tarjeta con las esquinas de las listas de iOS 26 y sin borde, como las secciones
    /// nativas. Sin `background`, el de las tarjetas.
    func card(padding: CGFloat = 16, background: Color? = nil) -> some View {
        modifier(CardStyle(padding: padding, background: background))
    }

    /// Una fila de `List` que es una tarjeta suelta: sin fondo ni separador, con 12 px entre
    /// tarjetas. Así se conservan los gestos de la lista (deslizar, arrastrar).
    func cardRow() -> some View {
        listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
    }

    /// El fondo de la app detrás de una pantalla (y de su `List` o `Form`).
    func screenBackground() -> some View {
        modifier(ScreenBackground())
    }

    /// Etiqueta de sección: mayúsculas pequeñas, en gris.
    func sectionLabelStyle() -> some View {
        modifier(SectionLabelStyle())
    }
}

private struct CardStyle: ViewModifier {
    @Environment(\.look) private var look
    let padding: CGFloat
    let background: Color?

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(background ?? Color(look.surface))
            .clipShape(.rect(cornerRadius: CGFloat(look.cardRadius)))
    }
}

private struct ScreenBackground: ViewModifier {
    @Environment(\.look) private var look

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background(Color(look.background))
    }
}

private struct SectionLabelStyle: ViewModifier {
    @Environment(\.look) private var look

    func body(content: Content) -> some View {
        content
            .scaledFont(11, .medium)
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(Color(look.secondaryText))
    }
}
