import Presentation
import SwiftUI
import ViewModels

/// Una sesión: el día del mes en un círculo del color de su rutina, la rutina, los dos primeros
/// ejercicios y los récords que tuvo. Sin terminar, el círculo va sin rellenar y lo dice.
struct HistoryRowView: View {
    @Environment(\.look) private var look
    let row: HistoryModel.Row
    /// La línea que la separa de la de arriba.
    let hasDivider: Bool

    var body: some View {
        HStack(spacing: 12) {
            DayCircle(row: row)
            VStack(alignment: .leading, spacing: 2) {
                Text(row.routine).scaledFont(16, .semibold).foregroundStyle(Color(look.text))
                Text(row.summary).scaledFont(14).foregroundStyle(Color(look.secondaryText)).lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            SessionTag(row: row)
        }
        .padding(.vertical, 9)
        .contentShape(.rect)
        .overlay(alignment: .top) {
            if hasDivider { ListSeparator() }
        }
    }
}
