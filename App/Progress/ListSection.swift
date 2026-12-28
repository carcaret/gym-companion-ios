import Presentation
import SwiftUI

/// Una sección con el aspecto de las de lista de iOS 26, fuera de una `List`: la cabecera encima,
/// las filas en un bloque redondeado (`ListCard`) y el pie debajo.
struct ListSection<Content: View, Header: View, Footer: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let header: Header
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header.padding(.horizontal, 16)
            ListCard { content }
            footer.padding(.horizontal, 16)
        }
    }
}

extension ListSection where Footer == EmptyView {
    init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header) {
        self.init(content: content, header: header, footer: { EmptyView() })
    }
}

/// El bloque redondeado de las filas de una sección, sin cabecera ni pie.
struct ListCard<Content: View>: View {
    @Environment(\.look) private var look
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(look.surface), in: .rect(cornerRadius: CGFloat(look.cardRadius)))
    }
}

/// La línea fina entre dos filas de una sección, con su sangría a la izquierda, como en iOS.
struct ListSeparator: View {
    @Environment(\.look) private var look
    let inset: CGFloat

    var body: some View {
        Rectangle().fill(Color(look.line)).frame(height: 0.5).padding(.leading, inset)
    }
}
