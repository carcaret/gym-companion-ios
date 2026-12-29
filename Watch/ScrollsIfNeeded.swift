import SwiftUI

/// Lo que cabe en la pantalla se queda quieto; si con letra grande no cabe, se desplaza.
struct ScrollsIfNeeded<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
    }
}
