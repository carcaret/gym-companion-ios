import Presentation
import SwiftUI

/// El título de una sección de una pantalla y, a su lado, un dato en pequeño. VoiceOver los dice juntos y
/// salta de una sección a otra con el rotor de encabezados.
struct SectionTitle: View {
    @Environment(\.look) private var look
    let title: String
    var detail: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(title).scaledFont(20, .bold).foregroundStyle(Color(look.text))
            if let detail {
                Text(detail).scaledFont(14).foregroundStyle(Color(look.secondaryText))
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
