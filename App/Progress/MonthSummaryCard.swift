import Presentation
import SwiftUI
import ViewModels

/// La tarjeta de Progreso con lo mejor del mes que toca, que abre su resumen.
struct MonthSummaryCard: View {
    @Environment(\.look) private var look
    let model: MonthSummaryModel

    var body: some View {
        NavigationLink(value: AppRoute.month(model.month)) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(model.cardTitle).scaledFont(17, .bold).foregroundStyle(Color(look.text))
                    Text(model.cardDetail).scaledFont(14).foregroundStyle(Color(look.secondaryText))
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward")
                    .scaledFont(14, .semibold)
                    .foregroundStyle(Color(look.secondaryText))
                    .accessibilityHidden(true)
            }
            .card()
        }
        .buttonStyle(.card)
        .accessibilityIdentifier(AccessibilityID.monthSummary)
    }
}
