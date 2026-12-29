import Presentation
import SwiftUI

extension View {
    /// Un botón con la forma de watchOS y los colores del aspecto (`Look.primaryButton`, `secondaryButton`).
    func pillButton(_ tones: ButtonTones) -> some View {
        buttonStyle(.borderedProminent)
            .tint(Color(tones.background))
            .foregroundStyle(Color(tones.text))
    }
}
