import Presentation
import SwiftUI
import ViewModels

/// El entreno terminado y guardado en Salud: tiempo, kcal y pulso medio.
struct SummaryView: View {
    @Environment(\.look) private var look
    let summary: WatchModel.Summary
    let done: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(WatchText.finished)
                        .font(.headline)
                    Text(WatchText.activity)
                        .font(.footnote)
                        .foregroundStyle(Color(look.accent))
                }
                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                    GridRow {
                        value(WatchText.duration, summary.duration, color: Color(look.warning))
                        value(WatchText.activeEnergy, summary.activeEnergy, color: Color(look.text))
                    }
                    GridRow {
                        value(WatchText.averageHeartRate, summary.averageHeartRate, color: Color(look.error))
                        value(WatchText.totalEnergy, summary.totalEnergy, color: Color(look.text))
                    }
                }
                Label(WatchText.savedToHealth, systemImage: "checkmark")
                    .font(.footnote)
                    .foregroundStyle(Color(look.success))
                Button(WatchText.done, action: done)
                    .accessibilityIdentifier(AccessibilityID.watchDone)
                    .centeredInRow()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func value(_ label: String, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Color(look.secondaryText))
            Text(value)
                .font(.title3.weight(.semibold).monospacedDigit())
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .accessibilityElement(children: .combine)
    }
}
