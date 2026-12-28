import Presentation
import SwiftUI
import ViewModels

/// «Últimas» en la ficha de un ejercicio (`ExerciseModel.Recent`): lo que falta para el objetivo, serie a
/// serie, y las barras de las últimas sesiones. Tocar una barra, o arrastrar por ellas, enseña arriba la suya, sin
/// bocadillo.
struct RecentCard: View {
    @Environment(\.look) private var look
    @Environment(\.dynamicTypeSize) private var typeSize
    let recent: ExerciseModel.Recent
    let day: RoutineTint?
    let touch: (ChartTouch<Int>) -> Void

    private static let chartHeight: CGFloat = 110

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                // Con letra grande, el peso y el objetivo debajo.
                let layout = typeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
                layout {
                    Text(recent.title)
                        .scaledFont(20, .bold)
                        .foregroundStyle(Color(recent.isBelowTarget ? look.belowTarget : look.color(day)))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityIdentifier(AccessibilityID.exerciseRecentTitle)
                    Text(recent.load).scaledNumber(14, .regular).foregroundStyle(Color(look.secondaryText))
                }
                Text(recent.origin)
                    .scaledFont(14)
                    .foregroundStyle(Color(look.secondaryText))
                    .fixedSize(horizontal: false, vertical: true)
            }
            SeriesGrid(count: recent.series.count) { box(recent.series[$0]) }
            StripChart(bars: recent.bars, day: day, height: Self.chartHeight, selection: .date, selected: recent.selectedBar, touch: touch)
        }
        .card()
    }

    private func box(_ series: ExerciseModel.SeriesResult) -> some View {
        VStack(spacing: 2) {
            Text(series.reps)
                .scaledNumber(26)
                .foregroundStyle(Color(look.reps(day, meetsTarget: series.meetsTarget)))
            Text(series.result)
                .scaledFont(12)
                .foregroundStyle(Color(series.meetsTarget == false ? look.belowTarget : look.secondaryText))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .padding(.vertical, 9)
        .padding(.horizontal, 2)
        .frame(maxWidth: .infinity)
        .background(Color(look.surface2), in: .rect(cornerRadius: CGFloat(look.boxRadius)))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(series.spoken)
    }
}
