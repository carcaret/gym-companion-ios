import Presentation
import SwiftUI
import ViewModels

/// El mes en la lista y sus entrenos, con el aspecto de la cabecera de sección que era: se va al
/// desplazar.
struct MonthHeader: View {
    @Environment(\.look) private var look
    let section: HistoryModel.MonthSection

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(section.title)
                .scaledFont(17, .semibold)
                .foregroundStyle(Color(look.text))
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(section.workouts)
                .scaledFont(13)
                .foregroundStyle(Color(look.secondaryText))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 18, leading: 20, bottom: 4, trailing: 20))
    }
}
