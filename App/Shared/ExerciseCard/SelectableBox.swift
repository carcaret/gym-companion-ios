import Presentation
import SwiftUI

/// El fondo de lo que se elige con un toque, con el borde del color del texto al elegirlo: la selección no
/// es un color más (repaso de la HIG, 2026-10-28).
struct SelectableBox: View {
    @Environment(\.look) private var look
    let isSelected: Bool
    let hasError: Bool
    let fill: RGB

    var body: some View {
        RoundedRectangle(cornerRadius: CGFloat(look.boxRadius))
            .fill(Color(fill))
            .overlay {
                if hasError || isSelected {
                    RoundedRectangle(cornerRadius: CGFloat(look.boxRadius))
                        .strokeBorder(Color(hasError ? look.error : look.text), lineWidth: 2.5)
                }
            }
    }
}
