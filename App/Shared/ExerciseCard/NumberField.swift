import Presentation
import SwiftUI

/// El número de la tarjeta que se puede teclear: el peso o las reps de una serie. Solo es el número: lo
/// que lo rodea (`adjustableNumber`) decide cuándo se escribe. Enseña siempre el valor, también sin el
/// teclado, así que al abrirlo nada cambia de sitio, y se abre con él escrito.
struct NumberField: View {
    @Environment(\.look) private var look
    /// Vacío, sin apuntar.
    let value: String
    /// Lo que se ve si está vacío.
    let placeholder: String
    let isDecimal: Bool
    /// Cómo se llama, para VoiceOver.
    let label: String
    let identifier: String
    @FocusState.Binding var isFocused: Bool
    let type: (String) -> Void
    let commit: () -> Void
    @State private var text = ""

    var body: some View {
        TextField(label, text: Binding(get: { isFocused ? text : value }, set: { write($0) }), prompt: Text(placeholder).foregroundStyle(Color(look.secondaryText)))
            .keyboardType(isDecimal ? .decimalPad : .numberPad)
            .multilineTextAlignment(.center)
            .focused($isFocused)
            // También el − / + con el teclado abierto: se ve el valor nuevo.
            .onChange(of: value, initial: true) { _, new in text = new }
            // Un botón no quita el foco: el modelo se queda con lo tecleado y lo aplica al salir del
            // campo o antes de la siguiente acción (`TypedValue`).
            .onChange(of: isFocused) { _, focused in
                guard !focused else { return }
                text = value
                commit()
            }
            .onDisappear { if isFocused { commit() } }
            // Sin escribir, los toques son del botón de detrás: el primero elige y el segundo abre el teclado.
            .allowsHitTesting(isFocused)
            .keepsOwnHold(isFocused)
            .accessibilityHidden(!isFocused)
            .accessibilityLabel(label)
            .accessibilityIdentifier(identifier)
    }

    private func write(_ new: String) {
        guard isFocused, new != text else { return }
        text = new
        type(new)
    }
}

extension View {
    /// Lo que se toca de un número de la tarjeta, para VoiceOver: «Serie 1, 10 repeticiones», deslizar
    /// arriba o abajo lo cambia, como un Stepper, y tocar dos veces lo elige o lo abre. Con el teclado
    /// abierto se calla: habla el campo.
    func adjustableNumber(label: String, value: String, isSelected: Bool, isTyping: Bool, identifier: String,
                          adjust: @escaping (Int) -> Void, activate: @escaping () -> Void) -> some View {
        accessibilityElement()
            .accessibilityLabel(label)
            .accessibilityValue(value)
            .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { activate() }
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: adjust(1)
                case .decrement: adjust(-1)
                @unknown default: break
                }
            }
            .accessibilityIdentifier(identifier)
            .accessibilityHidden(isTyping)
    }
}
