import Presentation
import SwiftUI

/// Una fila de opciones en píldoras (`ChoicePill`): el día en Entrenar, los filtros de Todos los ejercicios
/// y las medidas de la ficha. En una línea que se desplaza: con letra grande no caben a lo ancho.
struct PillRow<Pills: View>: View {
    var spacing: CGFloat = 6
    /// El margen de los lados, si la fila llega a los bordes de la pantalla: las píldoras pasan por él.
    var inset: CGFloat = 0
    @ViewBuilder let pills: Pills

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: spacing) { pills }.padding(.horizontal, inset)
        }
        .scrollIndicators(.hidden)
    }
}

/// Una opción entre varias: la elegida, rellena, y VoiceOver lo dice.
struct ChoicePill: View {
    let title: String
    let isSelected: Bool
    /// El día que le da el color; sin día, el de acento.
    let day: RoutineTint?
    let choose: () -> Void

    var body: some View {
        Button(title, action: choose)
            .buttonStyle(.dayPill(.small(isProminent: isSelected), day))
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
