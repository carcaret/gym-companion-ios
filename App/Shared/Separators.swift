import Presentation
import SwiftUI

/// La línea fina entre dos filas de una sección, con su sangría a la izquierda, como en iOS.
struct ListSeparator: View {
    @Environment(\.look) private var look
    var inset: CGFloat = 0

    var body: some View {
        Rectangle().fill(Color(look.line)).frame(height: 0.5).padding(.leading, inset)
    }
}

/// La línea entre dos filas sueltas, sobre el fondo de la pantalla.
struct RowLine: View {
    @Environment(\.look) private var look

    var body: some View {
        Rectangle().fill(Color(look.line)).frame(height: 1)
    }
}
