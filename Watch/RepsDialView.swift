import Presentation
import SwiftUI
import ViewModels

/// Cambiar las reps de una serie (#156): el dial, que se mueve con la corona o con el dedo, y debajo pasar de
/// serie (en la primera y en la última, la flecha que sobra queda en gris) y guardar. La ✕ de watchOS sale sin
/// cambiar nada. Sin color de fondo ni a todo el ancho: con una rueda del ancho del número basta (decisión del
/// usuario, 2026-12-29).
struct RepsDialView: View {
    @Environment(\.look) private var look
    let model: WatchModel
    let dial: WatchModel.RepsDial

    private static let arrowWidth: CGFloat = 46

    var body: some View {
        VStack(spacing: 6) {
            title
            RepsWheelView(reps: dial.reps, tint: Color(look.color(model.workoutTint))) { model.setReps($0) }
                .accessibilityIdentifier(AccessibilityID.watchRepsDial)
            buttons
        }
        // El número tiene que caber en su rueda.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        // La rueda se queda con el alto que dejan la fila de la ✕ y el borde de abajo.
        .padding(.top, -8)
        .padding(.bottom, 10)
        .ignoresSafeArea(edges: .bottom)
    }

    private var title: some View {
        VStack(spacing: 0) {
            Text(dial.exercise)
                .font(.headline)
                .foregroundStyle(Color(look.text))
            Text(dial.series)
                .font(.footnote.monospacedDigit())
                .foregroundStyle(Color(look.secondaryText))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        HStack(spacing: 6) {
            arrow("chevron.left", WatchText.previousSeries, isEnabled: dial.hasPrevious) { model.previousSeries() }
            Button {
                model.saveReps()
            } label: {
                Image(systemName: "checkmark")
                    .fontWeight(.bold)
                    .frame(maxWidth: .infinity)
            }
            .pillButton(look.primaryButton(model.workoutTint, in: .content))
            .handGestureShortcut(.primaryAction)
            .accessibilityLabel(WatchText.saveReps)
            .accessibilityIdentifier(AccessibilityID.watchSaveReps)
            arrow("chevron.right", WatchText.nextSeries, isEnabled: dial.hasNext) { model.nextSeries() }
                .accessibilityIdentifier(AccessibilityID.watchNextSeries)
        }
    }

    private func arrow(_ symbol: String, _ label: String, isEnabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .fontWeight(.semibold)
                .opacity(isEnabled ? 1 : WatchOpacity.disabled)
                .frame(maxWidth: .infinity)
        }
        .pillButton(look.secondaryButton(nil, in: .content))
        .frame(width: Self.arrowWidth)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}
