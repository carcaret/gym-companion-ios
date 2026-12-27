import Presentation
import SwiftUI

/// Las píldoras del rediseño, con los colores del aspecto y del día; encima de la cabecera, los que
/// tocan ahí (`lookPlace`). Con la etiqueta a lo ancho (`maxWidth: .infinity`), la píldora también.
struct DayPillButtonStyle: ButtonStyle {
    enum Kind: Equatable {
        case primary, secondary
        /// Se ve más baja, pero se toca en 44 pt: los chips y las acciones de la cabecera.
        /// `isProminent`, la opción elegida o la acción que manda.
        case small(isProminent: Bool)
    }

    @Environment(\.look) private var look
    @Environment(\.lookPlace) private var place
    let kind: Kind
    let day: RoutineTint?

    func makeBody(configuration: Configuration) -> some View {
        let tones = isProminent ? look.primaryButton(day, in: place) : look.secondaryButton(day, in: place)
        configuration.label
            .scaledFont(isSmall ? 14 : 17, .semibold)
            .padding(.vertical, isSmall ? 6 : 10)
            .padding(.horizontal, 16)
            .frame(minWidth: TouchTarget.minimum, minHeight: CGFloat(isSmall ? look.smallButtonHeight : look.buttonHeight))
            .foregroundStyle(Color(tones.text))
            .background(Color(tones.background), in: .capsule)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .frame(minHeight: TouchTarget.minimum)
            .contentShape(.rect)
    }

    private var isProminent: Bool {
        switch kind {
        case .primary: true
        case .secondary: false
        case .small(let isProminent): isProminent
        }
    }

    private var isSmall: Bool {
        switch kind {
        case .primary, .secondary: false
        case .small: true
        }
    }
}

extension ButtonStyle where Self == DayPillButtonStyle {
    static func dayPill(_ kind: DayPillButtonStyle.Kind, _ day: RoutineTint?) -> DayPillButtonStyle {
        DayPillButtonStyle(kind: kind, day: day)
    }
}
