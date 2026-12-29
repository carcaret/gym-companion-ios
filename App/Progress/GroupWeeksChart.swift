import Charts
import Presentation
import SwiftUI
import ViewModels

/// Las series de un grupo en cada semana, con su cifra dentro de la barra, y una línea en el mínimo de la
/// franja de referencia. Debajo, el primer día de cada una, con la de ahora resaltada.
struct GroupWeeksChart: View {
    @Environment(\.look) private var look
    let weeks: GroupModel.Weeks

    private static let height: CGFloat = 110
    /// Con menos, la cifra no cabe dentro de la barra y va encima.
    private static let minimumHeightWithNumber: CGFloat = 24

    var body: some View {
        Chart {
            ForEach(Array(weeks.bars.enumerated()), id: \.offset) { index, bar in
                let tones = look.weekBar(isCurrent: bar.isCurrent)
                let fits = Self.height * CGFloat(bar.level) >= Self.minimumHeightWithNumber
                BarMark(x: .value("Semana", Self.key(index)), yStart: .value("Series", 0.0), yEnd: .value("Series", bar.level), width: .inset(2.5))
                    .foregroundStyle(Color(tones.fill))
                    .cornerRadius(CGFloat(look.tagRadius))
                    .accessibilityLabel(bar.spoken)
                    .accessibilityIdentifier(AccessibilityID.groupWeek(index))
                    .annotation(position: fits ? .overlay : .top, alignment: fits ? .bottom : .center, spacing: 2) {
                        Text(bar.sets)
                            .scaledNumber(14, .semibold)
                            .foregroundStyle(Color(fits ? tones.text : look.text))
                            .fixedSize()
                            .padding(.bottom, fits ? 5 : 0)
                            .accessibilityHidden(true)  // ya lo dice cada barra
                    }
            }
            RuleMark(y: .value("Series", weeks.referenceLevel))
                .foregroundStyle(Color(look.groupBar.limit))
                .lineStyle(StrokeStyle(lineWidth: 2))
                .accessibilityHidden(true)
        }
        .chartXScale(domain: weeks.bars.indices.map(Self.key))
        .chartYScale(domain: 0.0...1.0)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let key = value.as(String.self), let index = Int(key) { dateLabel(weeks.bars[index]) }
                }
            }
        }
        .chartLegend(.hidden)
        .chartPlotStyle { $0.frame(height: Self.height) }
        // Ocho fechas y ocho cifras: más grandes se montarían unas con otras.
        .dynamicTypeSize(...DynamicTypeSize.large)
    }

    private func dateLabel(_ bar: GroupModel.WeekBar) -> some View {
        Text(bar.dateLabel)
            .scaledFont(11, bar.isCurrent ? .semibold : .regular)
            .foregroundStyle(Color(bar.isCurrent ? look.background : look.secondaryText))
            .fixedSize()
            .padding(.horizontal, 5)
            .padding(.vertical, 1)
            .background(bar.isCurrent ? Color(look.text) : .clear, in: .capsule)
    }

    private static func key(_ index: Int) -> String { "\(index)" }
}
