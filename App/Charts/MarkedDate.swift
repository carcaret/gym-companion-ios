import Presentation
import SwiftUI

/// La fecha de la sesión que se mira, resaltada debajo de las barras o de la gráfica de la ficha.
struct MarkedDate: View {
    @Environment(\.look) private var look
    let text: String
    var isMarked = true

    var body: some View {
        Text(text)
            .scaledFont(11, isMarked ? .semibold : .regular)
            .foregroundStyle(Color(isMarked ? look.background : look.secondaryText))
            .fixedSize()  // con letra grande, entera aunque roce la de al lado
            .padding(.horizontal, 6)
            .padding(.vertical, 1)
            .background(isMarked ? Color(look.text) : .clear, in: .capsule)
    }
}
