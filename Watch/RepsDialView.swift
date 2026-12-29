import Domain
import Presentation
import SwiftUI
import ViewModels

/// Cambiar las reps de una serie (#156): el dial, que se mueve con la corona o con el dedo, y debajo pasar de
/// serie y guardar. La ✕ de watchOS sale sin cambiar nada. Sin color de fondo ni a todo el ancho: con una
/// rueda del ancho del número basta (decisión del usuario, 2026-12-29).
struct RepsDialView: View {
    @Environment(\.look) private var look
    @FocusState private var isDialFocused: Bool
    let model: WatchModel
    let dial: WatchModel.RepsDial

    private static let dialWidth: CGFloat = 88
    private static let arrowWidth: CGFloat = 46

    var body: some View {
        VStack(spacing: 6) {
            title
            wheel
            buttons
        }
        // El número tiene que caber en su rueda.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .onAppear { isDialFocused = true }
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

    /// De más a menos: girar la corona hacia arriba suma.
    private var wheel: some View {
        Picker(WatchText.reps, selection: Binding(get: { dial.reps }, set: { model.setReps($0) })) {
            ForEach(RepsDraft.range.reversed(), id: \.self) { reps in
                Text("\(reps)")
                    .scaledNumber(40)
                    .foregroundStyle(Color(look.text))
                    .tag(reps)
            }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
        .defaultWheelPickerItemHeight(46)
        .tint(Color(look.color(model.workoutTint)))
        .focused($isDialFocused)
        .frame(width: Self.dialWidth)
        .frame(maxHeight: .infinity)
        .accessibilityIdentifier(AccessibilityID.watchRepsDial)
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
                .frame(maxWidth: .infinity)
        }
        .pillButton(look.secondaryButton(nil, in: .content))
        .frame(width: Self.arrowWidth)
        .disabled(!isEnabled)
        .accessibilityLabel(label)
    }
}
