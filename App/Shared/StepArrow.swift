import Presentation
import SwiftUI

/// Una flecha para pasar al mes o al año de al lado (el calendario del Historial y el resumen del mes);
/// apagada, si no hay más.
struct StepArrow: View {
    nonisolated static let disabledOpacity = 0.35

    @Environment(\.look) private var look
    let symbol: String
    /// Lo que dice VoiceOver: «Mes anterior».
    let label: String
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .scaledFont(17, .semibold)
                .foregroundStyle(Color(look.text).opacity(isEnabled ? 1 : Self.disabledOpacity))
                .frame(minWidth: TouchTarget.minimum, minHeight: TouchTarget.minimum)
                .contentShape(.rect)
        }
        .buttonStyle(DimmedButtonStyle())
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}
