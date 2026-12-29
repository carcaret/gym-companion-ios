import Presentation
import SwiftUI
import ViewModels

/// Dónde han quedado las casillas de la tarjeta (`ExerciseCard`), para poner encima sus botones: la tarjeta
/// es ya la etiqueta de otro, el que abre la lista, y un botón dentro de otro no recibe los toques.
struct SeriesRowKey: PreferenceKey {
    static let defaultValue: Anchor<CGRect>? = nil

    static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) {
        value = value ?? nextValue()
    }
}

/// Un botón transparente por casilla, que abre su dial. Son más altos que ellas: con el dedo no se acierta en
/// 25 pt.
struct SeriesButtons: View {
    let model: WatchModel
    let exercise: WatchModel.Exercise
    let row: Anchor<CGRect>

    private static let extraHeight: CGFloat = 9

    var body: some View {
        GeometryReader { proxy in
            let frame = proxy[row].insetBy(dx: 0, dy: -Self.extraHeight)
            HStack(spacing: 0) {
                ForEach(Array(exercise.editableSeries.enumerated()), id: \.offset) { series, label in
                    Button {
                        model.openReps(series: series, ofExerciseAt: exercise.id)
                    } label: {
                        Color.clear
                    }
                    .buttonStyle(.wholeArea)
                    .accessibilityLabel(label)
                    .accessibilityHint(WatchText.changeRepsHint)
                    .accessibilityIdentifier(AccessibilityID.watchSeries(series, exercise: exercise.id))
                }
            }
            .frame(width: frame.width, height: frame.height)
            .offset(x: frame.minX, y: frame.minY)
        }
    }
}
