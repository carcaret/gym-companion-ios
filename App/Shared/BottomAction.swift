import SwiftUI

/// El botón fijo abajo, a todo el ancho, encima de la barra de pestañas: una píldora de cristal
/// (`.glassPill`) sin fondo detrás, con las tarjetas pasando por debajo al desplazarse.
struct BottomAction: View {
    let title: String
    let action: () -> Void

    /// El margen de la barra de pestañas de iOS 26, para que los dos cristales tengan el mismo
    /// ancho (decisión del usuario, 2026-10-27). iOS no lo da: medido en el iPhone 17 Pro del CI
    /// (21 pt; las tarjetas van a 16). Si cambia con otra versión de iOS, se vuelve a medir.
    private static let tabBarMargin: CGFloat = 21

    var body: some View {
        Button(action: action) { Text(title).frame(maxWidth: .infinity) }
            .buttonStyle(.glassPill)
            .padding(.horizontal, Self.tabBarMargin)
            .padding(.vertical, 8)
    }
}
