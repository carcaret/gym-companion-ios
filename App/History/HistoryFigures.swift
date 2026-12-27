import Presentation
import SwiftUI
import ViewModels

/// Las dos fichas de encima del calendario: las semanas seguidas y los entrenos del año.
struct HistoryFigures: View {
    let model: HistoryModel

    var body: some View {
        HStack(spacing: 9) {
            HistoryFigure(figure: model.weekStreak)
            HistoryFigure(figure: model.yearWorkouts)
        }
        // Las dos igual de altas, aunque una etiqueta ocupe más líneas.
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct HistoryFigure: View {
    @Environment(\.look) private var look
    let figure: HistoryModel.Figure

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(figure.value).scaledNumber(34).foregroundStyle(Color(look.text))
            Text(figure.label).scaledFont(13).foregroundStyle(Color(look.secondaryText))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .card(padding: 14)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(figure.phrase)
    }
}
