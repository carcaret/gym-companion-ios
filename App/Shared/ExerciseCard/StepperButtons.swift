import Domain
import Presentation
import SwiftUI
import ViewModels

/// El único − / + de la tarjeta, que cambia lo elegido: el peso o una serie (rediseño, 2026-12-27; antes,
/// uno por cada parámetro).
struct StepperButtons: View {
    let parameter: LogParameter
    let adjust: (LogParameter, Int) -> Void

    var body: some View {
        HStack(spacing: 8) {
            button("minus", direction: -1, label: CardAccessibilityText.decrease(parameter), part: .minus)
            button("plus", direction: 1, label: CardAccessibilityText.increase(parameter), part: .plus)
        }
    }

    private func button(_ systemImage: String, direction: Int, label: String, part: AccessibilityID.ParameterPart) -> some View {
        Button { adjust(parameter, direction) } label: {
            Image(systemName: systemImage).frame(maxWidth: .infinity)
        }
        .buttonStyle(.dayPill(.secondary, nil))
        .accessibilityLabel(label)
        .accessibilityIdentifier(AccessibilityID.parameter(identifier, part))
    }

    /// Para los tests de UI: `weight-plus` o, con una serie elegida, `series-plus`.
    private var identifier: AccessibilityID.Parameter {
        switch parameter {
        case .weight: .weight
        case .reps: .series
        }
    }
}
