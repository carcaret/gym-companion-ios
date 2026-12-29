import Presentation
import SwiftUI
import ViewModels

/// La sesión que se mira en la ficha de un ejercicio (`ExerciseModel.ShownSession`), igual en las tres
/// pestañas: el peso a la izquierda, cómo fue a la derecha y las reps de cada serie, del color del día si llegan
/// al objetivo; debajo, las barras o la gráfica donde se elige.
struct SessionCard<Graph: View>: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    let session: ExerciseModel.ShownSession
    let day: RoutineTint?
    @ViewBuilder let graph: Graph

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            SeriesGrid(count: session.series.count) { box(session.series[$0]) }
            graph
        }
        .card()
    }

    /// El título, siempre a la derecha, también sin peso (decisión del usuario, 2026-12-29). Con letra
    /// grande no caben al lado: el peso y, debajo, el título.
    private var header: some View {
        let isLarge = typeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            if let weight = session.weight {
                Text(weight)
                    .scaledNumber(24)
                    .foregroundStyle(Color(look.text))
                    .fixedSize()
            }
            Text(session.title)
                .scaledFont(20, .bold)
                .foregroundStyle(Color(look.reps(day, meetsTarget: session.meetsTarget)))
                .lineLimit(isLarge ? nil : 1)
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: isLarge ? .leading : .trailing)
                .accessibilityValue(session.spokenDetail)
                .accessibilityIdentifier(AccessibilityID.exerciseShownTitle)
        }
    }

    private func box(_ series: ExerciseModel.SeriesResult) -> some View {
        Text(series.reps)
            .scaledNumber(28)
            .foregroundStyle(Color(look.reps(day, meetsTarget: series.meetsTarget)))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.vertical, 11)
            .padding(.horizontal, 2)
            .frame(maxWidth: .infinity)
            .background(Color(look.surface2), in: .rect(cornerRadius: CGFloat(look.boxRadius)))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(series.spoken)
    }
}
