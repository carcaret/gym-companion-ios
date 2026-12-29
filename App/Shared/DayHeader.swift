import Presentation
import SwiftUI

/// La letra del título de `DayHeader`.
enum DayHeaderSize {
    /// El nombre del día (Entrenar).
    case large
    /// Un nombre más largo (la ficha de un ejercicio).
    case medium
    /// Una sola fila (el entreno en curso).
    case small

    var titleFont: CGFloat {
        switch self {
        case .large: 38
        case .medium: 26
        case .small: 20
        }
    }
}

/// La cabecera propia de una pantalla, con los colores del aspecto y del día: a sangre, también bajo
/// la barra de estado, y con las esquinas de abajo redondeadas. Va la primera de la pantalla, sin
/// márgenes a los lados. Los huecos (`top`, encima del título; `trailing`, a su derecha; `action`,
/// debajo) son para lo que lleve cada pantalla, y crece con la letra.
///
/// La barra de iOS sigue ahí, transparente, con la nube y la flecha de volver: esconderla quita el gesto
/// de deslizar para volver. La pantalla le quita solo el título (`dayHeaderNavigation`).
struct DayHeader<Top: View, Trailing: View, Action: View>: View {
    @Environment(\.look) private var look
    private let title: String
    private let overline: String?
    private let subtitle: String?
    private let day: RoutineTint?
    private let size: DayHeaderSize
    private let top: Top
    private let trailing: Trailing
    private let action: Action

    /// `overline`: la línea de encima del título («Te toca hoy»).
    init(_ title: String, overline: String? = nil, subtitle: String? = nil, day: RoutineTint?, size: DayHeaderSize = .large,
         @ViewBuilder top: () -> Top = { EmptyView() },
         @ViewBuilder trailing: () -> Trailing = { EmptyView() },
         @ViewBuilder action: () -> Action = { EmptyView() }) {
        self.title = title
        self.overline = overline
        self.subtitle = subtitle
        self.day = day
        self.size = size
        self.top = top()
        self.trailing = trailing()
        self.action = action()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            top
            HStack(alignment: size == .small ? .center : .bottom, spacing: 8) {
                titles
                trailing
            }
            action
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .padding(.bottom, 18)
        .foregroundStyle(Color(look.headerTitle(day)))
        .background { backdrop }
        .environment(\.lookPlace, .header)
        // La hora y la batería, y los botones de la barra, claros u oscuros según lo que tengan debajo.
        .statusBar(look.statusBar(day))
        .toolbarColorScheme(look.statusBar(day) == .dark ? .light : .dark, for: .navigationBar)
        .syncIndicatorOnDayColor(look.statusBar(day) == .dark)
    }

    private var titles: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let overline { secondary(overline) }
            Text(title)
                .scaledFont(size.titleFont, .bold)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(AccessibilityID.headerTitle)
            if let subtitle { secondary(subtitle) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func secondary(_ text: String) -> some View {
        Text(text)
            .scaledFont(14, .medium)
            .foregroundStyle(Color(look.headerSubtitle(day)))
    }

    /// Sigue hacia arriba, fuera de la cabecera: así llena la barra de estado, también dentro de un
    /// `ScrollView` (donde `ignoresSafeArea` no llega) y cuando este se estira.
    private var backdrop: some View {
        UnevenRoundedRectangle(bottomLeadingRadius: CGFloat(look.headerRadius), bottomTrailingRadius: CGFloat(look.headerRadius), style: .continuous)
            .fill(Color(look.headerBackground(day)))
            .padding(.top, -1000)
    }
}

extension View {
    /// Una pantalla de una pila con `DayHeader`: su título lo escribe la cabecera; el de la barra sigue
    /// puesto para la flecha de volver de la siguiente y para VoiceOver, pero no se ve.
    func dayHeaderNavigation(_ title: String) -> some View {
        navigationTitle(title)
            .toolbar(removing: .title)
            .toolbarBackgroundVisibility(.hidden, for: .navigationBar)
    }
}
