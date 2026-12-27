import Presentation
import SwiftUI
import ViewModels

/// La mejor marca de un ejercicio: el peso más alto y las mejores reps con él. Una debajo de otra si, con
/// letra grande, no caben al lado.
struct ExerciseFigures: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let figures: [ExerciseModel.Figure]

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 9)) : AnyLayout(HStackLayout(spacing: 9))
        layout {
            ForEach(figures, id: \.self) { ExerciseFigure(figure: $0) }
        }
        // Las dos igual de altas, aunque una etiqueta ocupe más líneas.
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct ExerciseFigure: View {
    @Environment(\.look) private var look
    let figure: ExerciseModel.Figure

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(figure.value).scaledNumber(34).foregroundStyle(Color(look.text))
            Text(figure.label).scaledFont(13).foregroundStyle(Color(look.secondaryText))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .card(padding: 14)
        .accessibilityElement(children: .combine)
    }
}
