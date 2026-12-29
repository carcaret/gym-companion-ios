import Presentation
import SwiftUI
import ViewModels

/// La página de la izquierda mientras se mide: el pulso y las kcal, y «Terminar», que pregunta antes.
struct ControlsPage: View {
    @Environment(\.look) private var look
    let model: WatchModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 2) {
                metric(model.metrics.heartRate, unit: WatchText.heartRateUnit, color: Color(look.error))
                metric(model.metrics.activeEnergy, unit: WatchText.activeEnergyUnit, color: Color(look.text))
                metric(model.metrics.totalEnergy, unit: WatchText.totalEnergyUnit, color: Color(look.text))
                Button(role: .destructive) {
                    model.requestFinish()
                } label: {
                    Label(WatchText.finish, systemImage: "xmark")
                        .frame(maxWidth: .infinity)
                }
                .accessibilityIdentifier(AccessibilityID.watchFinish)
                .centeredInRow()
                .padding(.top, 8)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .alert(WatchText.finishTitle, isPresented: Binding(presentedWhile: { model.isFinishPromptPresented }, onDismiss: { model.cancelFinish() })) {
            Button(WatchText.finish, role: .destructive) { Task { await model.confirmFinish() } }
            Button(FormText.cancel, role: .cancel) { model.cancelFinish() }
        }
    }

    private func metric(_ value: String, unit: String, color: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(value)
                .font(.title2.weight(.semibold).monospacedDigit())
            Text(unit)
                .font(.caption2)
        }
        .foregroundStyle(color)
        .accessibilityElement(children: .combine)
    }
}
