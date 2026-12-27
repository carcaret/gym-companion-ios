import SwiftUI

/// Un botón que es su etiqueta, sin el fondo ni los márgenes de watchOS, y que se toca entero: la
/// fila del tiempo y las tarjetas.
struct WholeAreaButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

extension ButtonStyle where Self == WholeAreaButtonStyle {
    static var wholeArea: WholeAreaButtonStyle { WholeAreaButtonStyle() }
}
