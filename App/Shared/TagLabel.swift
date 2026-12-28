import SwiftUI

/// Un símbolo y su texto, seguidos, en una etiqueta. No es un `Label` porque en una `List` iOS le da la forma de
/// una fila (el símbolo en su columna, sin sitio para el texto): el récord salía como un óvalo enorme solo
/// con el trofeo (capturas del CI, 2026-12-28).
struct TagLabel: View {
    let text: String
    let systemImage: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage).accessibilityHidden(true)
            Text(text)
        }
    }
}
