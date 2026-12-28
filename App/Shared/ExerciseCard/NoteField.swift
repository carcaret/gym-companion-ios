import Presentation
import SwiftUI

/// La nota fija del ejercicio, con su chincheta: se escribe ahí mismo. Sin nota, lo mismo invita a ponerla.
struct NoteField: View {
    @Environment(\.look) private var look
    let note: String?
    let type: (String) -> Void
    let commit: () -> Void
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            // Centrada en la primera línea. Por arriba y no por la línea base: la de un campo vacío no es la
            // de su texto de ayuda, y la chincheta quedaba por encima.
            Text(verbatim: " ")
                .scaledFont(14)
                .frame(minWidth: 12)
                .overlay { Image(systemName: "pin.fill").scaledFont(12).fixedSize() }
                .accessibilityHidden(true)
            // En vertical, para que una nota larga se lea entera.
            TextField(CardAccessibilityText.note, text: $text, prompt: Text(WorkoutText.addNote).foregroundStyle(Color(look.secondaryText)),
                      axis: .vertical)
                .scaledFont(14)
                .submitLabel(.done)
                .focused($isFocused)
                .keepsOwnHold(isFocused)
                .accessibilityLabel(CardAccessibilityText.note)
                .accessibilityIdentifier(AccessibilityID.exerciseNote)
        }
        .foregroundStyle(Color(look.secondaryText))
        .frame(maxWidth: .infinity, minHeight: TouchTarget.minimum, alignment: .leading)
        // Lo que queda alrededor del texto también lo abre.
        .background { Rectangle().fill(.clear).contentShape(.rect).onTapGesture { isFocused = true } }
        .onAppear { text = note ?? "" }
        .onChange(of: note) { _, new in text = new ?? "" }
        .onChange(of: text) { _, new in write(new) }
        .onChange(of: isFocused) { _, focused in if !focused { commit() } }
        .onDisappear { if isFocused { commit() } }
    }

    /// En un campo de varias líneas, la tecla de aceptar escribe un salto: aquí cierra el teclado.
    private func write(_ new: String) {
        guard isFocused else { return }
        guard !new.contains(where: \.isNewline) else {
            text = new.filter { !$0.isNewline }
            isFocused = false
            return
        }
        type(new)
    }
}
