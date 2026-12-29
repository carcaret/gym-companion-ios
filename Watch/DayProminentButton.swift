import Presentation
import SwiftUI

extension View {
    /// El botón principal, con el color del día (`Look.primaryButton`) y la forma de watchOS.
    func dayProminent(_ day: RoutineTint?) -> some View {
        modifier(DayProminentButton(day: day))
    }
}

private struct DayProminentButton: ViewModifier {
    @Environment(\.look) private var look
    let day: RoutineTint?

    func body(content: Content) -> some View {
        let tones = look.primaryButton(day, in: .content)
        content
            .buttonStyle(.borderedProminent)
            .tint(Color(tones.background))
            .foregroundStyle(Color(tones.text))
    }
}
