import Domain
import Presentation
import SwiftUI
import ViewModels

/// El peso en grande. Se toca en todo el ancho: elegido, el − / + lo cambia, y otro toque abre el teclado.
struct WeightView: View {
    @Environment(\.look) private var look
    let card: ExerciseCard
    let actions: ExerciseCardView.CardActions?
    @FocusState private var isTyping: Bool

    private var isSelected: Bool { card.isEditable && card.selected == .weight }

    var body: some View {
        if let actions {
            number { NumberField(value: card.weightText, placeholder: LogText.kilograms(0), isDecimal: true,
                                 label: CardAccessibilityText.name(.weight), identifier: AccessibilityID.weightInput, isFocused: $isTyping,
                                 type: { actions.type(.weight, $0) }, commit: actions.commit) }
                .background {
                    box.contentShape(.rect(cornerRadius: CGFloat(look.boxRadius)))
                        .onTapGesture(perform: tap)
                        .adjustableNumber(label: CardAccessibilityText.name(.weight), value: spoken, isSelected: isSelected,
                                          isTyping: isTyping, identifier: AccessibilityID.parameter(.weight, .field),
                                          adjust: { actions.adjust(.weight, $0) }, activate: tap)
                }
        } else {
            number { Text(card.weightText) }
                .background { box }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(CardAccessibilityText.name(.weight))
                .accessibilityValue(spoken)
                .accessibilityIdentifier(AccessibilityID.parameter(.weight, .value))
        }
    }

    private var spoken: String { CardAccessibilityText.weight(card.weightText, hasError: card.hasWeightError) }

    private func number(@ViewBuilder _ value: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            value()
                .scaledNumber(46)
                .fixedSize()  // lo justo, para que la unidad vaya pegada
            Text(WorkoutText.kilograms)
                .scaledFont(20, .semibold)
                .foregroundStyle(Color(look.secondaryText))
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
        .foregroundStyle(Color(look.text))
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity)
    }

    private var box: some View {
        SelectableBox(isSelected: isSelected, hasError: card.hasWeightError, fill: look.surface)
    }

    private func tap() {
        guard case .reps(let series) = card.selected else {
            isTyping = true
            return
        }
        // Tocar otra vez la serie elegida la suelta, y el − / + vuelve al peso.
        actions?.focusSeries(series)
    }
}

/// El fondo de lo que se elige con un toque, con el borde del color del texto al elegirlo: la selección no
/// es un color más (repaso de la HIG, 2026-10-28).
struct SelectableBox: View {
    @Environment(\.look) private var look
    let isSelected: Bool
    let hasError: Bool
    let fill: RGB

    var body: some View {
        RoundedRectangle(cornerRadius: CGFloat(look.boxRadius))
            .fill(Color(fill))
            .overlay {
                if hasError || isSelected {
                    RoundedRectangle(cornerRadius: CGFloat(look.boxRadius))
                        .strokeBorder(Color(hasError ? look.error : look.text), lineWidth: 2.5)
                }
            }
    }
}
