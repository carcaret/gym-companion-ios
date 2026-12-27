import Presentation
import SwiftUI
import ViewModels

/// Las dos fichas de encima del calendario: las semanas seguidas y los entrenos del año.
struct HistoryFigures: View {
    let model: HistoryModel

    var body: some View {
        HStack(spacing: 9) {
            FigureTile(figure: model.weekStreak)
            FigureTile(figure: model.yearWorkouts)
        }
        // Las dos igual de altas, aunque una etiqueta ocupe más líneas.
        .fixedSize(horizontal: false, vertical: true)
    }
}
