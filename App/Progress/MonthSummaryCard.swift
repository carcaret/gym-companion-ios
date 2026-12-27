import Presentation
import SwiftUI
import ViewModels

/// La tarjeta de Progreso con el mes que toca, que abre su resumen. Provisional (#133): es de #139.
struct MonthSummaryCard: View {
    let model: MonthSummaryModel

    var body: some View {
        NavigationLink(value: AppRoute.month(model.month)) {
            MonthSummaryFigures(model: model).card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier(AccessibilityID.monthSummary)
    }
}

/// El mes y sus entrenos, lo mismo en la tarjeta que en la pantalla.
struct MonthSummaryFigures: View {
    @Environment(\.look) private var look
    let model: MonthSummaryModel

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(model.title).scaledFont(17, .semibold).foregroundStyle(Color(look.text))
            Text(model.workouts).scaledFont(14).foregroundStyle(Color(look.secondaryText))
        }
    }
}
